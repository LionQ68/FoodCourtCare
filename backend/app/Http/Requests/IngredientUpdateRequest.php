<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class IngredientUpdateRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'name' => 'sometimes|required|string|max:150',
            'name_th' => 'sometimes|nullable|string|max:150',
            'category_id' => 'sometimes|required|integer|exists:ingredient_categories,id',
            'base_unit' => 'sometimes|required|string|max:50',
            'display_unit' => 'sometimes|required|string|max:50',
            'weight_per_unit' => 'sometimes|required|numeric|min:0.01|max:999999.99',
            'density_g_per_ml' => 'sometimes|nullable|numeric|gt:0|max:999999.999999',
            'calories_100g' => 'sometimes|required|numeric|min:0|max:999999.99',
            'protein_100g' => 'sometimes|required|numeric|min:0|max:999999.99',
            'carbs_100g' => 'sometimes|required|numeric|min:0|max:999999.99',
            'fat_100g' => 'sometimes|required|numeric|min:0|max:999999.99',
            'sugar_100g' => 'sometimes|required|numeric|min:0|max:999999.99',
            'sodium_100g' => 'sometimes|required|numeric|min:0|max:999999.99',
            'nutrition_source' => 'sometimes|nullable|string|in:USDA,ThaiFDA,ThaiFCD,MEXT,Manufacturer,ReferenceRule,AI,Manual',
            'cost_per_unit' => 'nullable|numeric|min:0|max:999999.99',
            'supplier' => 'nullable|string|max:150',
            'barcode' => 'nullable|string|max:100',
            'notes' => 'nullable|string',
            'is_active' => 'sometimes|required|boolean',
            'image_file' => 'nullable|image|max:5120', // max 5MB
            'aliases' => 'nullable|array|max:50',
            'aliases.*' => 'required|string|max:150|distinct',
            'nutrient_values' => 'sometimes|nullable|array|max:26',
            'nutrient_values.*.code' => 'required|string|distinct|exists:nutrient_definitions,code',
            'nutrient_values.*.value' => 'nullable|numeric|min:0|max:999999.9999',
            'nutrient_values.*.status' => 'required|string|in:available,not_analysed,trace',
        ];
    }
}
