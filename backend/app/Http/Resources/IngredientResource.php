<?php

namespace App\Http\Resources;

use App\Support\ImagePathNormalizer;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class IngredientResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'vendor_id' => $this->vendor_id,
            'category_id' => $this->category_id,
            'category' => $this->category?->name ?? 'อื่นๆ',
            'name' => $this->name,
            'name_th' => $this->name_th,
            'display_name' => $this->display_name,
            'image' => $this->image,
            'image_url' => ImagePathNormalizer::normalize(
                $this->image,
                $request->getSchemeAndHttpHost()
            ),
            'base_unit' => $this->base_unit,
            'display_unit' => $this->display_unit,
            'weight_per_unit' => (float) $this->weight_per_unit,
            'density_g_per_ml' => $this->density_g_per_ml !== null
                ? (float) $this->density_g_per_ml
                : null,
            'calories_100g' => (float) $this->calories_100g,
            'protein_100g' => (float) $this->protein_100g,
            'carbs_100g' => (float) $this->carbs_100g,
            'fat_100g' => (float) $this->fat_100g,
            'sugar_100g' => (float) $this->sugar_100g,
            'sodium_100g' => (float) $this->sodium_100g,
            'nutrition_source' => $this->nutrition_source ?? 'Manual',
            'source_reference' => $this->whenLoaded('primarySourceReference', function () {
                $reference = $this->primarySourceReference;

                if (! $reference) {
                    return null;
                }

                return [
                    'source_code' => $reference->source?->code,
                    'source_name' => $reference->source?->name,
                    'source_record_id' => $reference->source_record_id,
                    'reference_name' => $reference->reference_name,
                    'reference_name_th' => $reference->reference_name_th,
                    'dataset_name' => $reference->dataset_name,
                    'dataset_version' => $reference->dataset_version,
                    'source_url' => $reference->source_url,
                    'basis_amount' => (float) $reference->reference_basis_amount,
                    'basis_unit' => $reference->reference_basis_unit,
                    'verification_status' => $reference->verification_status,
                    'verified_at' => $reference->verified_at?->toIso8601String(),
                ];
            }),
            'nutrient_values' => $this->whenLoaded('nutrientValues', function () {
                return $this->nutrientValues
                    ->sortBy(fn ($value) => $value->definition?->sort_order ?? PHP_INT_MAX)
                    ->values()
                    ->map(fn ($value) => [
                        'code' => $value->definition?->code,
                        'name' => $value->definition?->name,
                        'name_th' => $value->definition?->name_th,
                        'value' => $value->value === null ? null : (float) $value->value,
                        'unit' => $value->definition?->unit,
                        'status' => $value->status,
                        'source_nutrient_code' => $value->source_nutrient_code,
                    ])
                    ->all();
            }),
            'cost_per_unit' => $this->cost_per_unit ? (float) $this->cost_per_unit : null,
            'supplier' => $this->supplier,
            'barcode' => $this->barcode,
            'notes' => $this->notes,
            'is_active' => (bool) $this->is_active,
            'aliases' => $this->aliases ? $this->aliases->pluck('alias')->toArray() : [],

            // Backward compatibility
            'slug' => $this->slug,
            'unit' => $this->base_unit,
            'default_cost' => $this->cost_per_unit ?? 0.00,
            'nutrition' => [
                'calories' => (float) $this->calories_100g,
                'protein' => (float) $this->protein_100g,
                'carbs' => (float) $this->carbs_100g,
                'fat' => (float) $this->fat_100g,
                'sugar' => (float) $this->sugar_100g,
                'sodium' => (float) $this->sodium_100g,
                'serving_size_g' => 100.0,
            ],
        ];
    }
}
