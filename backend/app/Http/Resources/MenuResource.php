<?php

namespace App\Http\Resources;

use App\Services\ServingNutritionService;
use App\Support\ImagePathNormalizer;
use Illuminate\Http\Resources\Json\JsonResource;

class MenuResource extends JsonResource
{
    public function toArray($request): array
    {
        $rawImage = trim((string) $this->image) !== ''
            ? $this->image
            : $this->food?->default_image;
        $imageUrl = ImagePathNormalizer::normalize($rawImage, $request->getSchemeAndHttpHost());
        $isReadyToServe = $this->isReadyToServe();

        return [
            'id' => $this->id,
            'food_id' => $this->food_id,
            'vendor' => new VendorResource($this->whenLoaded('vendor')),
            'name' => $this->food?->name ?? '',
            'description' => $this->food?->description ?? '',
            'price' => $this->price,
            'image' => $rawImage,
            'image_url' => $imageUrl,
            'thumbnail' => $imageUrl,
            // Keep the persisted value available to management forms. The
            // customer-facing cook_time can intentionally be 0 for batch
            // recipes that are ready to serve.
            'cook_time_minutes' => $this->cook_time_minutes,
            'cook_time' => $isReadyToServe ? 0 : $this->cook_time_minutes,
            'is_ready_to_serve' => $isReadyToServe,
            'recipe_type' => $isReadyToServe ? 'batch' : ($this->food?->activeRecipe?->recipe_type ?? 'per_serving'),
            'calories' => $this->food?->nutrition?->calories ?? 0,
            'protein' => $this->food?->nutrition?->protein ?? 0,
            'carbs' => $this->food?->nutrition?->carbs ?? 0,
            'fat' => $this->food?->nutrition?->fat ?? 0,
            'sugar' => $this->food?->nutrition?->sugar ?? 0,
            'sodium' => $this->food?->nutrition?->sodium ?? 0,
            'nutrition' => [
                'calories' => $this->food?->nutrition?->calories ?? 0,
                'protein' => $this->food?->nutrition?->protein ?? 0,
                'carbs' => $this->food?->nutrition?->carbs ?? 0,
                'fat' => $this->food?->nutrition?->fat ?? 0,
                'sugar' => $this->food?->nutrition?->sugar ?? 0,
                'sodium' => $this->food?->nutrition?->sodium ?? 0,
            ],
            'active_recipe' => $this->food?->relationLoaded('activeRecipe') && $this->food?->activeRecipe
                ? new RecipeResource($this->food->activeRecipe)
                : null,
            'category_id' => $this->food?->category_id,
            'category' => $this->food?->category,
            'food' => $this->food ? [
                'id' => $this->food->id,
                'name' => $this->food->name,
                'default_image' => $this->food->default_image,
                'image' => $this->food->default_image,
                'image_path' => $this->food->default_image,
                'image_url' => ImagePathNormalizer::normalize($this->food->default_image, $request->getSchemeAndHttpHost()),
            ] : null,
            'status' => $this->status ?? 'active',
            'approval_status' => $this->approval_status ?? 'approved',
            'created_at' => $this->created_at,
            'deleted_at' => $this->deleted_at,
            'is_available' => $this->is_available,
            'taste_tags' => TasteTagResource::collection($this->whenLoaded('tasteTags')),
            'allergens' => AllergenResource::collection($this->whenLoaded('allergens')),
            // Phase 12G.1 — Serving Nutrition Foundation
            // Resolved locally from the container; service is stateless.
            ...app(ServingNutritionService::class)->resolveServingNutrition($this->resource),
        ];
    }
}
