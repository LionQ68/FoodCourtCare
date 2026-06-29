<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class MenuRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'vendor_id' => ['sometimes', 'exists:vendors,id'],
            'category_id' => ['nullable', 'exists:categories,id'],
            'name' => ['required', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'image' => ['nullable', 'string', 'max:255'],
            'price' => ['required', 'numeric', 'min:0'],
            'cook_time_minutes' => ['required', 'integer', 'min:1'],
            'is_recommended' => ['boolean'],
            'is_available' => ['boolean'],
            'taste_tag_ids' => ['array'],
            'taste_tag_ids.*' => ['exists:taste_tags,id'],
            'allergen_ids' => ['array'],
            'allergen_ids.*' => ['exists:allergens,id'],
        ];
    }
}
