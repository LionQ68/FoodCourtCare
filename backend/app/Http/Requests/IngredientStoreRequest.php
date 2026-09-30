<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class IngredientStoreRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'name' => 'required|string|max:150',
            'name_th' => 'nullable|string|max:150',
            'category_id' => 'required|integer|exists:ingredient_categories,id',
            'base_unit' => 'required|string|max:50',
            'display_unit' => 'required|string|max:50',
            'weight_per_unit' => 'required|numeric|min:0.01|max:999999.99',
            'density_g_per_ml' => 'nullable|numeric|gt:0|max:999999.999999',
            'calories_100g' => 'required|numeric|min:0|max:999999.99',
            'protein_100g' => 'required|numeric|min:0|max:999999.99',
            'carbs_100g' => 'required|numeric|min:0|max:999999.99',
            'fat_100g' => 'required|numeric|min:0|max:999999.99',
            'sugar_100g' => 'required|numeric|min:0|max:999999.99',
            'sodium_100g' => 'required|numeric|min:0|max:999999.99',
            'nutrition_source' => 'nullable|string|in:USDA,ThaiFDA,ThaiFCD,MEXT,Manufacturer,ReferenceRule,AI,Manual',
            'cost_per_unit' => 'nullable|numeric|min:0|max:999999.99',
            'supplier' => 'nullable|string|max:150',
            'barcode' => 'nullable|string|max:100',
            'notes' => 'nullable|string',
            'is_active' => 'nullable|boolean',
            'image_file' => 'nullable|image|max:5120', // max 5MB
            'aliases' => 'nullable|array|max:50',
            'aliases.*' => 'required|string|max:150|distinct',
            'nutrient_values' => 'nullable|array|max:26',
            'nutrient_values.*.code' => 'required|string|distinct|exists:nutrient_definitions,code',
            'nutrient_values.*.value' => 'nullable|numeric|min:0|max:999999.9999',
            'nutrient_values.*.status' => 'required|string|in:available,not_analysed,trace',
        ];
    }
}
