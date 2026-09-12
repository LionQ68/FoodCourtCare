<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class KitchenListRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'status' => 'nullable|string|in:pending,accepted,cooking,ready,served,cancelled',
            'priority' => 'nullable|string|in:normal,high,urgent',
        ];
    }
}
