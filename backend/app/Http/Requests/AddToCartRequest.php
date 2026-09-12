<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class AddToCartRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'vendor_menu_id' => 'required|integer|exists:vendor_menus,id',
            'quantity' => 'required|integer|min:1',
            'note' => 'nullable|string|max:500',
            'selected_options' => 'nullable|array',
            'selected_options.*' => 'integer|exists:vendor_menu_options,id',
        ];
    }
}
