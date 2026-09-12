<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class IngredientNutrition extends Model
{
    use HasFactory;

    protected $table = 'ingredient_nutritions';

    protected $fillable = [
        'ingredient_id',
        'calories',
        'protein',
        'carbs',
        'fat',
        'sugar',
        'sodium',
        'serving_size_g',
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
            'serving_size_g' => 'decimal:2',
        ];
    }

    public function ingredient()
    {
        return $this->belongsTo(Ingredient::class, 'ingredient_id');
    }
}
