<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class NutritionReference extends Model
{
    use HasFactory;

    protected $table = 'nutrition_references';

    protected $fillable = [
        'name',
        'category',
        'calories',
        'protein',
        'carbs',
        'fat',
        'sugar',
        'sodium',
        'aliases',
    ];

    protected function casts(): array
    {
        return [
            'calories' => 'decimal:2',
            'protein' => 'decimal:2',
            'carbs' => 'decimal:2',
            'fat' => 'decimal:2',
            'sugar' => 'decimal:2',
            'sodium' => 'decimal:2',
            'aliases' => 'array',
        ];
    }
}
