<?php

namespace App\Http\Requests\User;

use Illuminate\Foundation\Http\FormRequest;

class HealthProfileRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'age' => 'required|integer|min:1|max:120',
            'weight' => 'required|numeric|min:1',
            'height' => 'required|numeric|min:1',
        ];
    }
}
