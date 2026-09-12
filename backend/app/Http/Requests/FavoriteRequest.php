<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class FavoriteRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'menu_id' => ['required', 'exists:vendor_menus,id'],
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
