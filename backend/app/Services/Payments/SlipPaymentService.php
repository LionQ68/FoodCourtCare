<?php

namespace App\Services\Payments;

use App\Models\Payment;
use App\Models\PaymentVerificationAttempt;
use App\Services\NotificationService;
use App\Services\PaymentService;
use Carbon\CarbonImmutable;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Throwable;

class SlipPaymentService
{
    public function __construct(
        private SlipVerificationProviderInterface $provider,
        private SlipPaymentValidator $validator,
        private PaymentService $payments,
        private LocalSlipOcr $ocr,
        private OcrSlipParser $parser,
    ) {}

    public function submit(Payment $payment, UploadedFile $file, int $userId): Payment
    {
        if ($payment->vendor_id && $payment->payment_method === 'bank_transfer') {
            return app(VendorPaymentReviewService::class)->submit($payment, $file, $userId);
        }
        if ($payment->status !== 'paid' && $payment->payment_method === 'bank_transfer' && ! $payment->vendor_id) {
            abort(422, 'รายการโอนเข้าบัญชีกลางเดิมไม่รองรับการยืนยันโดยร้านค้า กรุณาติดต่อผู้ดูแลพร้อมสลิปเดิม ไม่ต้องโอนซ้ำ');
        }
        if ($payment->status === 'paid') {
            return $payment;
        }
        if ($payment->payment_method !== 'bank_transfer' || ! in_array(data_get($payment->raw_payload, 'flow'), ['central_transfer_v1', 'vendor_transfer_ocr_v1'], true)) {
            throw ValidationException::withMessages(['payment' => ['รายการนี้ไม่รองรับการโอนเข้าบัญชีกลาง กรุณาสร้างรายการใหม่']]);
        }
        if ($payment->provider === 'image_ocr' && config('services.slip_verification.mode') !== 'image_ocr') {
            throw ValidationException::withMessages(['payment' => ['โหมด OCR ชั่วคราวถูกปิดแล้ว กรุณาติดต่อผู้ดูแลและอย่าโอนซ้ำ']]);
        }
        $hash = hash_file('sha256', $file->getRealPath());
        $path = $file->storeAs('payment-slips/'.$payment->id, Str::uuid().'.'.$file->extension(), 'local');
        if (! $path) {
            throw new \RuntimeException('ไม่สามารถจัดเก็บสลิปได้ กรุณาลองใหม่');
        }
        $attempt = PaymentVerificationAttempt::create([
            'payment_id' => $payment->id, 'uploaded_by' => $userId,
            'slip_path' => $path, 'original_name' => $file->getClientOriginalName(),
            'mime_type' => $file->getMimeType(), 'file_size' => $file->getSize(),
            'file_hash' => $hash, 'provider' => $payment->provider, 'status' => 'processing',
        ]);

        try {
            // Serialise verification for a payment. Persist validated evidence before
            // fulfillment, so a failed order transaction can retry without reusing the provider API.
            $validated = DB::transaction(function () use ($payment, $attempt, $hash, $path) {
                $locked = Payment::lockForUpdate()->findOrFail($payment->id);
                if ($locked->status === 'paid') {
                    $attempt->update(['status' => 'superseded']);

                    return null;
                }
                $previous = $locked->verificationAttempts()->where('provider', $locked->provider)
                    ->where('status', 'validated')->first();
                if ($previous) {
                    $attempt->update(['status' => 'superseded']);
                    if ($previous->file_hash !== $hash) {
                        throw ValidationException::withMessages(['slip' => ['สลิปเดิมตรวจผ่านแล้ว กรุณาส่งสลิปเดิมเพื่อสร้างออเดอร์ต่อ ไม่ต้องโอนใหม่']]);
                    }

                    return $previous;
                }
                if ($locked->provider === 'image_ocr') {
                    $read = $this->ocr->read(Storage::disk('local')->path($path));
                    $result = $this->parser->parse($read['text'], $read['confidence']);
                } else {
                    $result = $this->provider->verify(Storage::disk('local')->path($path), (float) $locked->amount);
                }
                $result = $this->validator->validate($locked, $result);
                if ($result['verified']) {
                    $referenceHash = hash('sha256', trim($result['transaction_reference']));
                    // Unique constraints arbitrate simultaneous uploads across payments/servers.
                    $inserted = DB::table('payment_slip_claims')->insertOrIgnore([
                        'payment_id' => $locked->id, 'attempt_id' => $attempt->id,
                        'reference_hash' => $referenceHash, 'file_hash' => $hash,
                        'created_at' => now(), 'updated_at' => now(),
                    ]);
                    $historical = PaymentVerificationAttempt::where('payment_id', '!=', $locked->id)
                        ->where('status', 'verified')->where(function ($q) use ($hash, $result) {
                            $q->where('file_hash', $hash)->orWhere('transaction_reference', $result['transaction_reference']);
                        })->exists();
                    if (! $inserted || $historical) {
                        if ($inserted) {
                            DB::table('payment_slip_claims')->where('attempt_id', $attempt->id)->delete();
                        }
                        $result = array_merge($result, ['verified' => false, 'rejection_code' => 'DUPLICATE_SLIP', 'rejection_reason' => 'ธุรกรรมนี้เคยถูกใช้กับรายการชำระเงินอื่นแล้ว']);
                    }
                }
                $attempt->update([
                    'status' => $result['verified'] ? 'validated' : 'rejected',
                    'transaction_reference' => $result['transaction_reference'] ?? null,
                    'detected_amount' => $result['amount'] ?? null,
                    'transferred_at' => $this->transferTimeForStorage($result['transferred_at'] ?? null),
                    'sender_name' => $result['sender_name'] ?? null,
                    'receiver_name' => $result['receiver_name'] ?? null,
                    'receiver_account' => $result['receiver_account'] ?? null,
                    'rejection_code' => $result['rejection_code'] ?? null,
                    'rejection_reason' => $result['rejection_reason'] ?? null,
                    'provider_payload' => $result['payload'] ?? null,
                ]);
                if (! $result['verified']) {
                    app(NotificationService::class)->slipFailed($locked, $attempt);
                }

                return $attempt;
            });
        } catch (ValidationException $e) {
            DB::transaction(function () use ($attempt, $payment) {
                $attempt->update(['status' => 'rejected']);
                app(NotificationService::class)->slipFailed($payment, $attempt);
            });
            throw $e;
        } catch (Throwable $e) {
            DB::transaction(function () use ($attempt, $payment) {
                $attempt->update(['status' => 'provider_error', 'rejection_code' => 'PROVIDER_ERROR', 'rejection_reason' => 'บริการตรวจสอบสลิปขัดข้อง กรุณาลองใหม่ ไม่ต้องโอนซ้ำ']);
                app(NotificationService::class)->slipFailed($payment, $attempt);
            });
            report($e);
            throw new \RuntimeException('บริการตรวจสอบสลิปขัดข้อง กรุณาลองใหม่ ไม่ต้องโอนซ้ำ');
        }

        if ($validated?->status === 'rejected') {
            throw ValidationException::withMessages(['slip' => [$validated->rejection_reason ?? 'สลิปไม่ผ่านการตรวจสอบ กรุณาแนบใหม่']]);
        }
        if ($validated) {
            try {
                $this->payments->confirmPayment($payment, ['slip_verification_attempt_id' => $validated->id]);
            } catch (Throwable $e) {
                report($e);
                if ($payment->refresh()->status === 'paid') {
                    // An after-commit broadcast failure cannot undo a completed payment.
                    return $payment;
                }
                // Keep the validated attempt and unique claim reserved for this payment.
                throw new \RuntimeException('สลิปตรวจผ่านแล้ว แต่สร้างออเดอร์ไม่สำเร็จ กรุณาส่งสลิปเดิมอีกครั้ง ไม่ต้องโอนใหม่');
            }
        }

        return $payment->refresh();
    }

    private function transferTimeForStorage(mixed $value): ?CarbonImmutable
    {
        if (! is_string($value) || ! preg_match('/^\d{4}-\d{2}-\d{2}T/', $value)) {
            return null;
        }
        try {
            // Bank responses include an offset; database timestamps do not.
            return CarbonImmutable::parse($value)->setTimezone(config('app.timezone', 'UTC'));
        } catch (Throwable) {
            return null;
        }
    }
}
