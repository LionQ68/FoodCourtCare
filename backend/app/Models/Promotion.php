<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Promotion extends Model
{
    use HasFactory;

    protected $table = 'promotions';

    protected $fillable = [
        'name',
        'type',
        'minimum_spend',
        'discount_value',
        'maximum_discount',
        'start_at',
        'end_at',
        'is_active',
        'priority',
        'stackable',
    ];

    protected function casts(): array
    {
        return [
            'minimum_spend' => 'decimal:2',
            'discount_value' => 'decimal:2',
            'maximum_discount' => 'decimal:2',
            'start_at' => 'datetime',
            'end_at' => 'datetime',
            'is_active' => 'boolean',
            'priority' => 'integer',
            'stackable' => 'boolean',
        ];
    }
}
