<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class IngredientNutrientValue extends Model
{
    use HasFactory;

    protected $fillable = [
        'ingredient_id',
        'nutrient_definition_id',
        'source_reference_id',
        'value',
        'status',
        'source_nutrient_code',
    ];

    protected function casts(): array
    {
        return [
            'value' => 'decimal:4',
        ];
    }

    public function ingredient()
    {
        return $this->belongsTo(Ingredient::class);
    }

    public function definition()
    {
        return $this->belongsTo(NutrientDefinition::class, 'nutrient_definition_id');
    }

    public function sourceReference()
    {
        return $this->belongsTo(IngredientSourceReference::class, 'source_reference_id');
    }
}
