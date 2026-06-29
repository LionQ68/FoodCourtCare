<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class QueueStatusRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'status' => ['required', 'in:waiting,preparing,ready,called,served,cancelled'],
            'note' => ['nullable', 'string'],
        ];
    }
}
