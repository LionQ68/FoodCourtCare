<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class VendorMenuOptionGroupResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'vendor_menu_id' => $this->vendor_menu_id,
            'name' => $this->name,
            'selection_type' => $this->selection_type,
            'minimum' => $this->minimum,
            'maximum' => $this->maximum,
            'sort_order' => $this->sort_order,
            'options' => VendorMenuOptionResource::collection($this->whenLoaded('options')),
        ];
    }
}
