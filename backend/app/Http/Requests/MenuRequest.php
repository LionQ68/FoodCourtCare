<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class MenuRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        if ($this->has('ingredients') && is_string($this->input('ingredients'))) {
            $decoded = json_decode($this->input('ingredients'), true);
            if (is_array($decoded)) {
                $this->merge(['ingredients' => $decoded]);
            }
        }
    }

    public function rules(): array
    {
        $creating = $this->isMethod('post');

        $rules = [
            // Accepted for legacy clients, but MenuController always derives and
            // overrides ownership from the authenticated vendor.
            'vendor_id' => ['sometimes', 'integer', 'exists:vendors,id'],
            'category_id' => ['nullable', 'exists:categories,id'],
            'name' => [$creating ? 'required' : 'sometimes', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'price' => [$creating ? 'required' : 'sometimes', 'numeric', 'min:0'],
            'cook_time_minutes' => [$creating ? 'required' : 'sometimes', 'integer', 'min:1'],
            'is_recommended' => ['sometimes', 'boolean'],
            'is_available' => ['sometimes', 'boolean'],
            'taste_tag_ids' => ['array'],
            'taste_tag_ids.*' => ['exists:taste_tags,id'],
            'allergen_ids' => ['array'],
            'allergen_ids.*' => ['exists:allergens,id'],
            'recipe_type' => ['sometimes', Rule::in(['per_serving', 'batch'])],
            'yield_servings' => ['sometimes', 'required_if:recipe_type,batch', 'integer', 'min:1'],
            'cooked_batch_weight_g' => [
                'nullable',
                'numeric',
                'gt:0',
                'prohibited_unless:recipe_type,batch',
            ],
            'ingredients' => [$creating ? 'required' : 'sometimes', 'array', 'min:1'],
            'ingredients.*.ingredient_id' => ['required', 'integer', 'distinct:strict', 'exists:ingredients,id'],
            'ingredients.*.quantity' => ['required', 'numeric', 'gt:0'],
            'ingredients.*.unit' => ['required', 'string', 'max:50'],
            'ingredients.*.loss_percent' => ['nullable', 'numeric', 'min:0', 'max:100'],
            'suggestion_context' => ['nullable', 'array'],
            'suggestion_context.original_menu_name' => ['required_with:suggestion_context', 'string', 'max:255'],
            'suggestion_context.candidate_key' => [
                'required_with:suggestion_context',
                'string',
                'max:191',
                'regex:/^(template|recipe):[A-Za-z0-9_-]+$/',
            ],
            'suggestion_context.candidate_name' => ['nullable', 'string', 'max:255'],
            'suggestion_context.session_id' => ['nullable', 'uuid'],
        ];

        if ($this->hasFile('image')) {
            $rules['image'] = ['file', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'];
        } else {
            $rules['image'] = ['nullable', 'string', 'max:255'];
        }

        return $rules;
    }
}
