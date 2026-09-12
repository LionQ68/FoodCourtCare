<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Recipe extends Model
{
    use HasFactory;

    protected $table = 'recipes';

    protected $fillable = [
        'food_id',
        'name',
        'description',
        'recipe_type',
        'yield_servings',
        'cooked_batch_weight_g',
        'version',
        'is_active',
    ];

    protected $appends = ['total_cost'];

    protected function casts(): array
    {
        return [
            'version' => 'integer',
            'yield_servings' => 'integer',
            'cooked_batch_weight_g' => 'decimal:4',
            'is_active' => 'boolean',
        ];
    }

    public function food()
    {
        return $this->belongsTo(Food::class, 'food_id');
    }

    public function ingredients()
    {
        return $this->hasMany(RecipeIngredient::class, 'recipe_id')->orderBy('sort_order');
    }

    /**
     * Expose total cost of ingredients in the recipe as an accessor.
     */
    public function getTotalCostAttribute(): float
    {
        return (float) $this->ingredients->sum(function ($item) {
            $cost = $item->ingredient?->default_cost ?? 0;
            $quantity = $item->quantity;
            $lossMultiplier = 1 + ($item->loss_percent / 100);

            return $cost * $quantity * $lossMultiplier;
        });
    }
}
