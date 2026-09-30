<?php

namespace App\Services;

use App\Models\Notification;
use App\Models\NotificationOutbox;
use App\Models\Order;
use App\Models\OrderNotification;
use App\Models\Payment;
use App\Models\PaymentVerificationAttempt;
use App\Models\Review;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use InvalidArgumentException;
use Throwable;

class NotificationService
{
    public function slipFailed(Payment $payment, PaymentVerificationAttempt $attempt): void
    {
        $this->enqueue($payment->checkoutSession->user, "payment:{$payment->id}:attempt:{$attempt->id}:failed",
            'payment.slip_failed', 'ตรวจสอบสลิปไม่สำเร็จ',
            ($payment->vendor?->name ?? 'รายการชำระเงิน').' — '.($attempt->rejection_reason ?: 'กรุณาตรวจสอบสลิปแล้วแนบใหม่ ไม่ต้องโอนซ้ำ'),
            ['payment_id' => $payment->id, 'vendor_id' => $payment->vendor_id, 'attempt_id' => $attempt->id]);
    }

    public function vendorOrder(Order $order, bool $cancelled = false): void
    {
        $owner = $order->vendor?->owner;
        if (! $owner) {
            return;
        }
        $event = $cancelled ? 'cancelled' : 'new';
        $notification = $this->enqueue($owner, "order:{$order->id}:vendor:{$event}", "order.vendor_{$event}",
            $cancelled ? 'ออเดอร์ถูกยกเลิก' : 'มีออเดอร์ใหม่เข้าครัว',
            "ออเดอร์ {$order->order_number} — ".($cancelled ? 'กรุณาตรวจสอบรายการที่ยกเลิก' : 'ยืนยันการชำระเงินแล้ว กรุณารับออเดอร์ในครัว KDS'),
            ['order_id' => $order->id, 'vendor_id' => $order->vendor_id]);
        $this->deliverAfterCommit($notification);
    }

    public function reviewRequested(Order $order): void
    {
        $this->enqueue(
            $order->user,
            "order:{$order->id}:review:requested",
            'review.requested',
            'อาหารเป็นอย่างไรบ้าง?',
            'ให้คะแนน '.($order->vendor?->name ?? 'ร้านอาหาร').' จากออเดอร์ '.$order->order_number,
            ['order_id' => $order->id, 'vendor_id' => $order->vendor_id]
        );
    }

    public function reviewReplied(Review $review): void
    {
        $this->enqueue(
            $review->user,
            "review:{$review->id}:vendor:replied",
            'review.replied',
            'ร้านค้าตอบกลับรีวิวของคุณ',
            ($review->vendor?->name ?? 'ร้านอาหาร').'ได้ตอบกลับคะแนนและความคิดเห็นของคุณ',
            [
                'review_id' => $review->id,
                'order_id' => $review->order_id,
                'vendor_id' => $review->vendor_id,
            ]
        );
    }

    /** Save delivery intent within the business transaction, never deliver here. */
    public function enqueue(User $recipient, string $eventKey, string $type, string $title, string $message, array $data = []): NotificationOutbox
    {
        if (trim($eventKey) === '') {
            throw new InvalidArgumentException('A stable notification event key is required.');
        }

        return NotificationOutbox::firstOrCreate([
            'user_id' => $recipient->id, 'event_key' => hash('sha256', $eventKey),
        ], [
            'type' => $type, 'title' => $title, 'message' => $message,
            'data' => $data, 'available_at' => now(),
        ]);
    }

    /** Deliver promptly after a successful business transaction; the outbox remains the retry source. */
    public function deliverAfterCommit(NotificationOutbox $event): void
    {
        $eventId = $event->id;
        DB::afterCommit(fn () => $this->deliver($eventId));
    }

    /**
     * Send order notification, log in database, and prepare for future provider hooks.
     */
    public function send(
        Order $order,
        string $title,
        string $body,
        string $channel = 'in_app',
        array $payload = [],
        bool $deliverAfterCommit = false
    ): OrderNotification {
        if ($channel !== 'in_app') {
            throw new InvalidArgumentException('Only in_app delivery is configured.');
        }

        return DB::transaction(function () use ($order, $title, $body, $payload, $deliverAfterCommit) {
            $status = $payload['status'] ?? $order->status;
            $event = $this->enqueue($order->user, "order:{$order->id}:status:{$status}",
                'order.status_changed', $title, $body,
                array_merge($payload, ['order_id' => $order->id, 'vendor_id' => $order->vendor_id, 'status' => $status]));
            $event = NotificationOutbox::whereKey($event->id)->lockForUpdate()->firstOrFail();
            if ($deliverAfterCommit) {
                $this->deliverAfterCommit($event);
            }
            if ($event->order_notification_id) {
                return OrderNotification::findOrFail($event->order_notification_id);
            }
            $legacy = OrderNotification::create([
                'order_id' => $order->id, 'user_id' => $order->user_id,
                'vendor_id' => $order->vendor_id, 'channel' => 'in_app', 'in_app' => true,
                'title' => $title, 'body' => $body, 'payload' => $event->data, 'status' => 'pending',
            ]);
            $event->update(['order_notification_id' => $legacy->id]);

            return $legacy;
        });
    }

    /** Called by a separate worker after commit; retries cannot roll back orders. */
    public function deliver(int $id): bool
    {
        return DB::transaction(function () use ($id) {
            $event = NotificationOutbox::whereKey($id)->lockForUpdate()->first();
            if (! $event || $event->status === 'delivered') {
                return true;
            }
            if ($event->attempts >= 5 || $event->available_at->isFuture()) {
                return false;
            }
            try {
                DB::transaction(function () use ($event) {
                    $this->writeInbox($event);
                    if ($event->order_notification_id) {
                        OrderNotification::whereKey($event->order_notification_id)->update([
                            'status' => $event->read_at ? 'read' : 'sent', 'sent_at' => now(),
                        ]);
                    }
                    $event->update(['status' => 'delivered', 'delivered_at' => now(),
                        'attempts' => $event->attempts + 1, 'last_error' => null]);
                });

                return true;
            } catch (Throwable $error) {
                $event->refresh();
                $attempt = $event->attempts + 1;
                $event->update(['status' => 'failed', 'attempts' => $attempt,
                    'available_at' => now()->addSeconds(min(3600, 30 * (2 ** ($attempt - 1)))),
                    'last_error' => class_basename($error)]);

                return false;
            }
        });
    }

    protected function writeInbox(NotificationOutbox $event): void
    {
        Notification::firstOrCreate([
            'user_id' => $event->user_id, 'event_key' => $event->event_key,
        ], [
            'type' => $event->type, 'title' => $event->title, 'message' => $event->message,
            'data' => $event->data, 'read_at' => $event->read_at, 'created_at' => $event->created_at,
        ]);
    }
}
