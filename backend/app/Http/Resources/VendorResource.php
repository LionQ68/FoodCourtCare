<?php

namespace App\Http\Resources;

use Illuminate\Http\Resources\Json\JsonResource;

class VendorResource extends JsonResource
{
    public function toArray($request): array
    {
        return [
            'id' => $this->id,
            'shop_name' => $this->shop_name,
            'description' => $this->description,
            'logo' => $this->logo,
            'is_active' => $this->is_active,
            'created_at' => $this->created_at,
        ];
    }
}
