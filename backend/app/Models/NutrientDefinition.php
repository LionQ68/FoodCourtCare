<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class NutrientDefinition extends Model
{
    use HasFactory;

    protected $fillable = [
        'code',
        'name',
        'name_th',
        'unit',
        'sort_order',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'sort_order' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function ingredientValues()
    {
        return $this->hasMany(IngredientNutrientValue::class);
    }
}
