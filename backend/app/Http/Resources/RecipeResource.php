<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class RecipeResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'food_id' => $this->food_id,
            'name' => $this->name,
            'description' => $this->description,
            'recipe_type' => $this->recipe_type,
            'yield_servings' => (int) $this->yield_servings,
            'cooked_batch_weight_g' => $this->cooked_batch_weight_g !== null
                ? (float) $this->cooked_batch_weight_g
                : null,
            'serving_weight_g' => $this->recipe_type === 'batch'
                && $this->cooked_batch_weight_g !== null
                && (int) $this->yield_servings > 0
                    ? round((float) $this->cooked_batch_weight_g / (int) $this->yield_servings, 2)
                    : null,
            'version' => $this->version,
            'is_active' => $this->is_active,
            'total_cost' => $this->total_cost,
            'ingredients' => RecipeIngredientResource::collection($this->whenLoaded('ingredients')),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
