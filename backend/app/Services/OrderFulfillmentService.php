<?php

namespace App\Services;

use App\Models\KitchenTicket;
use App\Models\Order;
use App\Models\OrderEvent;
use App\Models\OrderStatusHistory;
use App\Models\User;
use App\Models\VendorMenu;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class OrderFulfillmentService
{
    protected OrderEtaService $etaService;

    protected NotificationService $notificationService;

    public function __construct(OrderEtaService $etaService, NotificationService $notificationService)
    {
        $this->etaService = $etaService;
        $this->notificationService = $notificationService;
    }

    /**
     * Enforces the state transition matrix rules.
     */
    public function validateTransition(string $current, string $new): void
    {
        if ($current === $new) {
            return;
        }

        $allowed = [
            'pending' => ['paid', 'cancelled'],
            'paid' => ['accepted', 'cancelled', 'refund_requested'],
            'accepted' => ['preparing', 'cancelled', 'refund_requested'],
            'preparing' => ['ready', 'cancelled', 'refund_requested'],
            'ready' => ['completed'],
            'refund_requested' => ['refunded'],
            'cancelled' => ['refunded'],
        ];

        if (! isset($allowed[$current]) || ! in_array($new, $allowed[$current], true)) {
            throw ValidationException::withMessages([
                'status' => ['ไม่สามารถเปลี่ยนสถานะคำสั่งซื้อจาก "'.$current.'" เป็น "'.$new.'" ได้'],
            ]);
        }
    }

    /**
     * Transitions an Order status, logs histories/events, recalculates ETAs, and triggers notifications.
     */
    public function changeStatus(
        Order $order,
        string $newStatus,
        string $changedByType,
        ?int $changedById = null,
        ?string $reason = null,
        array $metadata = []
    ): Order {
        if ($order->status === $newStatus) {
            return $order;
        }

        $this->validateTransition($order->status, $newStatus);

        return DB::transaction(function () use ($order, $newStatus, $changedByType, $changedById, $reason, $metadata) {
            $oldStatus = $order->status;

            // 1. Perform status-specific modifications
            if ($newStatus === 'paid') {
                $this->generateImmutableReceipt($order);
            } elseif ($newStatus === 'completed') {
                $order->completed_at = now();
            }

            $order->status = $newStatus;
            $order->save();

            // 2. Synchronize KDS Kitchen Ticket status if linked
            $this->syncKitchenTicketStatus($order, $newStatus);

            // 3. Create status history log
            OrderStatusHistory::create([
                'order_id' => $order->id,
                'old_status' => $oldStatus,
                'new_status' => $newStatus,
                'changed_by_type' => $changedByType,
                'changed_by_id' => $changedById,
                'reason' => $reason,
                'metadata' => $metadata,
                'created_at' => now(),
            ]);

            // 4. Create timeline event
            OrderEvent::create([
                'order_id' => $order->id,
                'event_type' => 'status_change',
                'title' => $this->statusTitle($newStatus),
                'description' => $reason ?: $this->statusDescription($newStatus),
                'payload' => array_merge(['old_status' => $oldStatus, 'new_status' => $newStatus], $metadata),
                'created_at' => now(),
            ]);

            // 5. Recalculate ETAs dynamically
            $this->etaService->calculateEtas($order);

            // 6. Dispatch Notifications
            $this->dispatchNotifications($order, $newStatus);

            return $order->refresh();
        });
    }

    /**
     * Copy historical menu items (and customization options snapshots) back to a new cart.
     */
    public function reorder(int $orderId, User $user): array
    {
        $order = Order::findOrFail($orderId);
        $cartService = app(CartService::class);

        // Fetch options snapshots from original checkout session if available
        $payment = $order->payment;
        $checkoutItems = $payment && $payment->checkoutSession
            ? $payment->checkoutSession->items->keyBy('vendor_menu_id')
            : collect();

        return DB::transaction(function () use ($order, $user, $cartService, $checkoutItems) {
            // Clear current cart first
            $cartService->clearCart($user);

            foreach ($order->items as $item) {
                $menu = VendorMenu::find($item->vendor_menu_id);

                // Validation rules
                if (! $menu || ! $menu->is_available) {
                    throw ValidationException::withMessages([
                        'reorder' => ['เมนูอาหารบางรายการไม่สามารถสั่งซ้ำได้เนื่องจากสินค้าหมดหรือยกเลิกขายแล้ว'],
                    ]);
                }

                // Extract option IDs from snapshots
                $selectedOptionIds = [];
                if ($checkoutItems->has($item->vendor_menu_id)) {
                    $co = $checkoutItems->get($item->vendor_menu_id);
                    $selectedOptionIds = collect($co->selected_options ?? [])->pluck('id')->toArray();
                }

                $cartService->addToCart(
                    $user,
                    $item->vendor_menu_id,
                    $item->quantity,
                    $item->notes,
                    $selectedOptionIds
                );
            }

            return $cartService->getSummary($user);
        });
    }

    /**
     * Generates flat immutable receipt snapshot.
     */
    protected function generateImmutableReceipt(Order $order): void
    {
        $receiptNumber = 'REC-'.now()->format('Ymd').'-'.str_pad($order->id, 6, '0', STR_PAD_LEFT);

        $itemsList = [];
        foreach ($order->items as $item) {
            $itemsList[] = [
                'name' => $item->menu->food->name ?? $item->menu->name,
                'image' => $item->menu->image ?? $item->menu->food?->default_image,
                'quantity' => $item->quantity,
                'unit_price' => (float) $item->unit_price,
                'subtotal' => (float) $item->total_price,
                'notes' => $item->notes,
                'nutrition_snapshot' => $item->nutrition_snapshot,
            ];
        }

        $receiptSnapshot = [
            'receipt_number' => $receiptNumber,
            'order_number' => $order->order_number,
            'pricing' => [
                'subtotal' => (float) $order->subtotal,
                'service_charge' => (float) ($order->payment->service_charge ?? 0.0),
                'vat' => (float) $order->tax,
                'grand_total' => (float) $order->total,
                'discount' => (float) ($order->payment->discount ?? 0.0),
            ],
            'items' => $itemsList,
            'issued_at' => now()->toDateTimeString(),
        ];

        $order->receipt_number = $receiptNumber;
        $order->receipt_snapshot = $receiptSnapshot;
    }

    /**
     * Synchronize KDS status actions.
     */
    protected function syncKitchenTicketStatus(Order $order, string $newStatus): void
    {
        $ticket = KitchenTicket::where('order_id', $order->id)->first();
        if (! $ticket) {
            return;
        }

        $kds = app(KitchenService::class);
        try {
            if ($newStatus === 'accepted' && $ticket->status === 'pending') {
                $kds->acceptTicket($ticket->id);
            } elseif ($newStatus === 'preparing' && $ticket->status === 'accepted') {
                $kds->startCooking($ticket->id);
            } elseif ($newStatus === 'ready' && $ticket->status === 'cooking') {
                $kds->markReady($ticket->id);
            } elseif ($newStatus === 'completed' && $ticket->status === 'ready') {
                $kds->markServed($ticket->id);
            } elseif ($newStatus === 'cancelled' && in_array($ticket->status, ['pending', 'accepted'], true)) {
                $kds->cancelTicket($ticket->id);
            }
        } catch (\InvalidArgumentException $e) {
            // Prevent failure of status transition if KDS state transitions were already modified manually
        }
    }

    public function dispatchNotifications(Order $order, string $status): void
    {
        $title = $this->statusTitle($status);
        $body = ($order->vendor?->name ?? 'ร้านค้า').' • '.$order->order_number.' — '.$this->statusDescription($status);

        app(NotificationService::class)->send($order, $title, $body, 'in_app', [
            'order_id' => $order->id,
            'status' => $status,
        ], true);
        if ($status === 'cancelled') {
            $this->notificationService->vendorOrder($order, true);
        }
        if ($status === 'completed') {
            $this->notificationService->reviewRequested($order);
        }
    }

    protected function statusTitle(string $status): string
    {
        return match ($status) {
            'pending' => 'รอชำระเงิน',
            'paid' => 'ชำระเงินสำเร็จ',
            'accepted' => 'รับคำสั่งซื้อแล้ว',
            'preparing' => 'กำลังเตรียมอาหาร',
            'ready' => 'อาหารปรุงเสร็จแล้ว',
            'completed' => 'ส่งมอบสำเร็จ',
            'cancelled' => 'ยกเลิกคำสั่งซื้อ',
            'refund_requested' => 'ร้องขอคืนเงิน',
            'refunded' => 'คืนเงินชำระเสร็จสิ้น',
            default => 'อัปเดตสถานะการสั่งซื้อ',
        };
    }

    protected function statusDescription(string $status): string
    {
        return match ($status) {
            'pending' => 'กรุณาชำระเงินเพื่อส่งคำสั่งซื้อไปยังห้องครัว',
            'paid' => 'ได้รับยอดชำระเงินเรียบร้อยแล้ว กำลังรอร้านค้ายอมรับรายการ',
            'accepted' => 'ร้านค้ายอมรับรายการแล้ว กำลังส่งเข้าขั้นตอนเข้าครัวปรุง',
            'preparing' => 'พ่อครัวกำลังปรุงเมนูสุดพิเศษของคุณอย่างพิถีพิถัน',
            'ready' => 'ปรุงเสร็จร้อนๆ เรียบร้อยแล้ว! กรุณามารับที่เคาน์เตอร์',
            'completed' => 'ขอบคุณที่ใช้บริการ ขอยินดีต้อนรับสู่ความอร่อยในมื้อถัดไป',
            'cancelled' => 'รายการอาหารของคุณถูกยกเลิกแล้ว',
            'refund_requested' => 'ส่งคำร้องขอคืนเงินสำหรับรายการสั่งซื้อนี้แล้ว',
            'refunded' => 'ระบบทำการคืนยอดเงินชำระเรียบร้อยแล้ว',
            default => 'สถานะรายการถูกเปลี่ยน',
        };
    }
}
