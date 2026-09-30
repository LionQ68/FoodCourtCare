<?php

namespace App\Http\Resources;

use App\Support\ImagePathNormalizer;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Http\Resources\MissingValue;

class PaymentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $attempt = $this->whenLoaded('verifiedAttempt');
        if ($attempt instanceof MissingValue || $attempt === null) {
            $attempt = $this->relationLoaded('verificationAttempts')
                ? $this->verificationAttempts->first()
                : null;
        }

        $receiver = data_get($this->raw_payload, 'receiver');

        return [
            'id' => $this->id,
            'checkout_session_id' => $this->checkout_session_id,
            'vendor_id' => $this->vendor_id,
            'receiver' => $receiver ? [
                'name' => $receiver['name'],
                'account_name' => $receiver['account_name'],
                'account_number' => $receiver['account_number'],
                'bank_code' => $receiver['bank_code'],
                'payment_qr_url' => ImagePathNormalizer::normalize($receiver['qr_path'], $request->getSchemeAndHttpHost()),
            ] : null,
            'vendor' => $this->whenLoaded('vendor', function () {
                return [
                    'id' => $this->vendor?->id,
                    'shop_name' => $this->vendor?->shop_name ?? $this->vendor?->name,
                    'payment_qr_url' => ImagePathNormalizer::normalize(
                        $this->vendor?->payment_qr,
                        request()->getSchemeAndHttpHost(),
                    ),
                ];
            }),
            'provider_reference' => $this->provider_reference,
            'payment_method' => $this->payment_method,
            'verification_method' => $this->provider,
            'bank_verified' => data_get($this->raw_payload, 'bank_verified', false) === true,
            'verification_warning' => $this->provider === 'image_ocr' ? 'ตรวจข้อมูลจากรูปสลิปเท่านั้น ยังไม่ได้ยืนยันกับธนาคาร' : null,
            'status' => $this->status,
            'review' => data_get($this->raw_payload, 'review'),
            'amount' => $this->amount,
            'currency' => $this->currency,
            'paid_at' => $this->paid_at,
            'order_id' => $this->order_id,
            'order_ids' => $this->whenLoaded(
                'orders',
                fn () => $this->orders->pluck('id')->values(),
            ),
            'verification' => $attempt ? [
                'status' => $attempt->status,
                'detected_amount' => $attempt->detected_amount,
                'transferred_at' => $attempt->transferred_at,
                'sender_name' => $attempt->sender_name,
                'receiver_name' => $attempt->receiver_name,
                'receiver_account' => $attempt->receiver_account,
                'transaction_reference' => $attempt->transaction_reference,
                'rejection_code' => $attempt->rejection_code,
                'rejection_reason' => $attempt->rejection_reason,
                'verified_at' => $attempt->verified_at,
            ] : null,
            'created_at' => $this->created_at,
        ];
    }
}
