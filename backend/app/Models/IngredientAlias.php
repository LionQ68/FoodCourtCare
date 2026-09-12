<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class IngredientAlias extends Model
{
    use HasFactory;

    protected $table = 'ingredient_aliases';

    protected $fillable = [
        'ingredient_id',
        'alias',
    ];

    public function ingredient()
    {
        return $this->belongsTo(Ingredient::class, 'ingredient_id');
    }
}
