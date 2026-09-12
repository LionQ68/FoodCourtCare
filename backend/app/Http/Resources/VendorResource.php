<?php

namespace App\Http\Resources;

use App\Support\ImagePathNormalizer;
use Illuminate\Http\Resources\Json\JsonResource;

class VendorResource extends JsonResource
{
    public function toArray($request): array
    {
        $logoUrl = ImagePathNormalizer::normalize($this->logo, $request->getSchemeAndHttpHost());
        $coverImageUrl = ImagePathNormalizer::normalize($this->cover_image, $request->getSchemeAndHttpHost());
        $paymentQrUrl = ImagePathNormalizer::normalize($this->payment_qr, $request->getSchemeAndHttpHost());

        return [
            'id' => $this->id,
            'shop_name' => $this->name,
            'description' => $this->description,
            'phone' => $this->phone,
            'building' => $this->building,
            'booth_number' => $this->booth_number,
            'location' => trim(($this->building ?? '').' '.($this->booth_number ?? '')),
            'opens_at' => $this->opens_at ? substr($this->opens_at, 0, 5) : null,
            'closes_at' => $this->closes_at ? substr($this->closes_at, 0, 5) : null,
            'logo' => $this->logo,
            'logo_url' => $logoUrl,
            'cover_image' => $this->cover_image,
            'cover_image_url' => $coverImageUrl,
            'payment_qr' => $this->payment_qr,
            'payment_qr_url' => $paymentQrUrl,
            'payment_account_name' => $this->payment_account_name,
            'payment_account_number' => $this->payment_account_number,
            'payment_bank_code' => $this->payment_bank_code,
            'category_id' => $this->category_id,
            'category_name' => $this->category?->name,
            'status' => $this->status ?? 'pending',
            'is_open' => (bool) ($this->is_open ?? true),
            'is_active' => (bool) ($this->is_active ?? true),
            'rating' => (float) ($this->rating ?? 0.0),
            'owner' => [
                'name' => $this->owner?->name,
                'email' => $this->owner?->email,
            ],
        ];
    }
}
