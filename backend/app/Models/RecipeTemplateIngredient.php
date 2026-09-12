<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class RecipeTemplateIngredient extends Model
{
    protected $fillable = ['ingredient_id', 'quantity', 'unit', 'sort_order'];

    protected function casts(): array
    {
        return ['quantity' => 'decimal:4', 'sort_order' => 'integer'];
    }

    public function template()
    {
        return $this->belongsTo(RecipeTemplate::class, 'recipe_template_id');
    }

    public function ingredient()
    {
        return $this->belongsTo(Ingredient::class);
    }
}
