<?php

namespace App\Services\Payments;

use App\Models\Payment;
use App\Models\PaymentVerificationAttempt;
use App\Services\NotificationService;
use App\Services\PaymentService;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class VendorPaymentReviewService
{
    public function submit(Payment $payment, UploadedFile $file, int $userId): Payment
    {
        $notificationId = null;
        $payment = DB::transaction(function () use ($payment, $file, $userId, &$notificationId) {
            $payment = Payment::lockForUpdate()->findOrFail($payment->id);
            abort_unless((int) $payment->checkoutSession->user_id === $userId, 403);
            if ($payment->status === 'paid' || data_get($payment->raw_payload, 'review.status') === 'pending') {
                return $payment;
            }
            abort_unless($payment->status === 'pending' && $payment->vendor_id, 422);
            $hash = hash_file('sha256', $file->getRealPath());
            abort_if(DB::table('payment_slip_claims')->where('file_hash', $hash)->where('payment_id', '!=', $payment->id)->exists(), 422, 'รูปสลิปนี้ถูกใช้แล้ว');
            $path = $file->storeAs('payment-slips/'.$payment->id, Str::uuid().'.'.$file->extension(), 'local');
            abort_unless($path, 500, 'ไม่สามารถจัดเก็บสลิปได้');
            $attempt = PaymentVerificationAttempt::create(['payment_id' => $payment->id, 'uploaded_by' => $userId,
                'slip_path' => $path, 'original_name' => $file->getClientOriginalName(), 'mime_type' => $file->getMimeType(),
                'file_size' => $file->getSize(), 'file_hash' => $hash, 'provider' => 'vendor_review', 'status' => 'pending_review']);
            // Old unfulfilled OCR evidence cannot authorize the new manual flow.
            DB::table('payment_slip_claims')->where('payment_id', $payment->id)->delete();
            $payload = $payment->raw_payload;
            $payload['review'] = ['status' => 'pending', 'attempt_id' => $attempt->id, 'submitted_at' => now()->toIso8601String()];
            $payment->update(['provider' => 'vendor_review', 'raw_payload' => $payload]);
            $customer = $payment->checkoutSession->user;
            $items = $payment->checkoutSession->items()
                ->whereHas('vendorMenu', fn ($query) => $query->where('vendor_id', $payment->vendor_id))
                ->with('vendorMenu.food')
                ->get()
                ->map(fn ($item) => [
                    'name' => $item->vendorMenu?->food?->name ?? $item->vendorMenu?->name ?? 'เมนูอาหาร',
                    'quantity' => (int) $item->quantity,
                ])->values();
            $itemSummary = $items
                ->map(fn ($item) => $item['quantity'].'x '.$item['name'])
                ->join(', ');
            $event = app(NotificationService::class)->enqueue(
                $payment->vendor->owner,
                "payment:{$payment->id}:review:{$attempt->id}",
                'payment.vendor_review',
                'ลูกค้าส่งสลิป รอตรวจสอบการชำระเงิน',
                'ลูกค้า '.$customer->name.' • '.$itemSummary.' • ยอด '.number_format((float) $payment->amount, 2).' บาท',
                [
                    'payment_id' => $payment->id,
                    'vendor_id' => $payment->vendor_id,
                    'attempt_id' => $attempt->id,
                    'customer_name' => $customer->name,
                    'amount' => (float) $payment->amount,
                    'currency' => $payment->currency,
                    'items' => $items->all(),
                ]
            );
            $notificationId = $event->id;

            return $payment;
        });

        // Deliver only after the payment transaction commits. If inbox delivery
        // fails, the durable outbox remains available for the scheduled retry.
        if ($notificationId !== null) {
            app(NotificationService::class)->deliver($notificationId);
        }

        return $payment;
    }

    public function decide(int $id, int $ownerId, int $attemptId, bool $approve, string $note): Payment
    {
        return DB::transaction(function () use ($id, $ownerId, $attemptId, $approve, $note) {
            $payment = Payment::whereHas('vendor', fn ($q) => $q->where('user_id', $ownerId))->lockForUpdate()->findOrFail($id);
            if ($payment->status === 'paid' && $approve) {
                return $payment;
            }
            abort_unless($payment->status === 'pending' && data_get($payment->raw_payload, 'review.status') === 'pending'
                && (int) data_get($payment->raw_payload, 'review.attempt_id') === $attemptId, 409, 'รายการนี้เปลี่ยนแล้ว กรุณารีเฟรช');
            $attempt = $payment->verificationAttempts()->whereKey($attemptId)->firstOrFail();
            $payload = $payment->raw_payload;
            $payload['review'] = array_merge($payload['review'], ['status' => $approve ? 'approved' : 'rejected', 'reviewed_by' => $ownerId, 'reviewed_at' => now()->toIso8601String()]);
            if ($approve) {
                $reference = strtoupper(preg_replace('/\s+/', '', trim($note)));
                if ($reference === '') {
                    $reference = "MANUAL-APPROVAL-{$payment->id}-{$attemptId}";
                }
                abort_unless(DB::table('payment_slip_claims')->insertOrIgnore(['payment_id' => $payment->id, 'attempt_id' => $attemptId,
                    'file_hash' => $attempt->file_hash, 'reference_hash' => hash('sha256', $reference), 'created_at' => now(), 'updated_at' => now()]), 422, 'รูปสลิปหรือเลขอ้างอิงนี้ถูกใช้แล้ว');
                $attempt->update(['status' => 'validated', 'transaction_reference' => $reference]);
                $payment->update(['raw_payload' => $payload]);
                app(PaymentService::class)->confirmPayment($payment, ['slip_verification_attempt_id' => $attemptId]);
            } else {
                $attempt->update(['status' => 'rejected', 'rejection_code' => 'VENDOR_REJECTED', 'rejection_reason' => $note]);
                $payment->update(['raw_payload' => $payload]);
                app(NotificationService::class)->slipFailed($payment, $attempt);
            }

            return $payment->refresh();
        });
    }
}
