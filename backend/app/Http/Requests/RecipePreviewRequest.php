<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class RecipePreviewRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'servings' => ['sometimes', 'integer', 'min:1'],
            'recipe_type' => ['sometimes', Rule::in(['per_serving', 'batch'])],
            'yield_servings' => ['sometimes', 'required_if:recipe_type,batch', 'integer', 'min:1'],
            'cooked_batch_weight_g' => [
                'nullable',
                'numeric',
                'gt:0',
                'prohibited_unless:recipe_type,batch',
            ],
            'ingredients' => ['required', 'array', 'min:1'],
            'ingredients.*.ingredient_id' => ['required', 'integer', 'distinct:strict', 'exists:ingredients,id'],
            'ingredients.*.quantity' => ['required', 'numeric', 'gt:0'],
            'ingredients.*.unit' => ['required', 'string', 'max:50'],
            'ingredients.*.loss_percent' => ['sometimes', 'numeric', 'min:0', 'max:100'],
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $validator): void {
            if ($this->exists('servings') && $this->exists('yield_servings')) {
                $validator->errors()->add(
                    'yield_servings',
                    'Do not send legacy servings together with yield_servings.'
                );
            }

            if ($this->input('recipe_type') === 'per_serving'
                && $this->exists('yield_servings')
                && (int) $this->input('yield_servings') !== 1) {
                $validator->errors()->add(
                    'yield_servings',
                    'Per-serving recipes must have a yield of exactly 1.'
                );
            }
        });
    }
}
