<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class MenuNameAlias extends Model
{
    protected $fillable = [
        'canonical_term', 'alias', 'term_type', 'version', 'status',
        'is_active', 'created_by', 'reviewed_by', 'reviewed_at', 'review_note',
    ];

    protected function casts(): array
    {
        return [
            'version' => 'integer',
            'is_active' => 'boolean',
            'reviewed_at' => 'datetime',
        ];
    }
}
