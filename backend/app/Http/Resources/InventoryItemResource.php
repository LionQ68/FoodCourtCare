<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class InventoryItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'warehouse_id' => $this->warehouse_id,
            'ingredient_id' => $this->ingredient_id,
            'quantity' => $this->quantity,
            'reserved_quantity' => $this->reserved_quantity,
            'available_quantity' => $this->available_quantity,
            'average_cost' => $this->average_cost,
            'last_cost' => $this->last_cost,
            'warehouse' => new WarehouseResource($this->whenLoaded('warehouse')),
            'ingredient' => new IngredientResource($this->whenLoaded('ingredient')),
        ];
    }
}
