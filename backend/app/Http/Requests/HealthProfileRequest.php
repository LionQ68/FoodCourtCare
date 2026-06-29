<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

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
            'notes' => ['nullable', 'string'],
        ];
    }
}
