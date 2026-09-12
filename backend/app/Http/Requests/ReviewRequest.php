<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class ReviewRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'vendor_id' => ['required', 'exists:vendors,id'],
            'menu_id' => ['nullable', 'exists:vendor_menus,id'],
            'rating' => ['required', 'integer', 'min:1', 'max:5'],
            'comment' => ['nullable', 'string'],
        ];
    }

    public function validated($key = null, $default = null): array
    {
        $validated = parent::validated();
        if (isset($validated['menu_id'])) {
            $validated['vendor_menu_id'] = $validated['menu_id'];
            unset($validated['menu_id']);
        }

        return $validated;
    }
}
