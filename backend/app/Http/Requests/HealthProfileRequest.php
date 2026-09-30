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
            'sex_for_nutrition' => ['nullable', Rule::in(['male', 'female', 'unspecified'])],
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
            'disease_profiles' => ['nullable', 'array'],
            'disease_profiles.*.disease_id' => ['required', 'integer', 'distinct', 'exists:diseases,id'],
            'disease_profiles.*.severity' => ['nullable', 'string', 'max:50'],
            'disease_profiles.*.stage_system' => ['nullable', Rule::in(['KDIGO_2024'])],
            'disease_profiles.*.stage_code' => ['nullable', Rule::in(['unknown', 'G1', 'G2', 'G3a', 'G3b', 'G4', 'G5', 'G5D'])],
            'disease_profiles.*.secondary_stage_code' => ['nullable', Rule::in(['unknown', 'A1', 'A2', 'A3'])],
            'disease_profiles.*.dialysis_status' => ['nullable', Rule::in(['none', 'hemodialysis', 'peritoneal_dialysis', 'unknown'])],
            'disease_profiles.*.clinician_confirmed' => ['nullable', 'boolean'],
            'disease_profiles.*.clinical_metadata' => ['nullable', 'array'],
            'allergens' => ['nullable', 'array'],
            'allergens.*' => ['integer', 'exists:allergens,id'],
        ];
    }
}
