<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class KitchenTicketItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'ticket_id' => $this->ticket_id,
            'order_item_id' => $this->order_item_id,
            'vendor_menu_id' => $this->vendor_menu_id,
            'quantity' => $this->quantity,
            'station_status' => $this->station_status,
            'notes' => $this->notes,
            'vendor_menu' => new MenuResource($this->whenLoaded('vendorMenu')),
        ];
    }
}
