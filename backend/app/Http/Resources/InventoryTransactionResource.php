<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class InventoryTransactionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'warehouse_id' => $this->warehouse_id,
            'ingredient_id' => $this->ingredient_id,
            'transaction_type' => $this->transaction_type,
            'quantity' => $this->quantity,
            'before_quantity' => $this->before_quantity,
            'after_quantity' => $this->after_quantity,
            'unit_cost' => $this->unit_cost,
            'reference_type' => $this->reference_type,
            'reference_id' => $this->reference_id,
            'remark' => $this->remark,
            'created_by' => $this->created_by,
            'created_at' => $this->created_at,
            'warehouse' => new WarehouseResource($this->whenLoaded('warehouse')),
            'ingredient' => new IngredientResource($this->whenLoaded('ingredient')),
        ];
    }
}
