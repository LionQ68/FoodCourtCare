<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class RecipeIngredientResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'recipe_id' => $this->recipe_id,
            'ingredient_id' => $this->ingredient_id,
            'quantity' => $this->quantity,
            'unit' => $this->unit,
            'converted_quantity_g' => $this->converted_quantity_g !== null
                ? (float) $this->converted_quantity_g
                : null,
            'loss_percent' => $this->loss_percent,
            'optional' => $this->optional,
            'sort_order' => $this->sort_order,
            'ingredient' => new IngredientResource($this->whenLoaded('ingredient')),
        ];
    }
}
