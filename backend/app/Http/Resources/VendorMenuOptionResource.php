<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class VendorMenuOptionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'option_group_id' => $this->option_group_id,
            'name' => $this->name,
            'price_adjustment' => $this->price_adjustment,
            'is_default' => $this->is_default,
            'sort_order' => $this->sort_order,
        ];
    }
}
