<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class HealthProfileRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'age' => ['nullable', 'integer', 'min:1', 'max:120'],
            'weight' => ['nullable', 'numeric', 'min:1'],
            'height' => ['nullable', 'numeric', 'min:1'],
            'bmi' => ['nullable', 'numeric', 'min:1'],
            'gender' => ['nullable', Rule::in(['male', 'female', 'other', 'prefer_not_to_say'])],
            'activity_level' => ['nullable', Rule::in([
                'sedentary',
                'lightly_active',
                'moderately_active',
                'very_active',
                'extra_active',
            ])],
            'notes' => ['nullable', 'string'],
            'diseases' => ['nullable', 'array'],
            'diseases.*' => ['integer', 'exists:diseases,id'],
            'allergens' => ['nullable', 'array'],
            'allergens.*' => ['integer', 'exists:allergens,id'],
        ];
    }
}
