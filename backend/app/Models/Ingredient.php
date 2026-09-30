<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Str;

class Ingredient extends Model
{
    use HasFactory;

    protected $table = 'ingredients';

    protected $fillable = [
        'vendor_id',
        'category_id',
        'name',
        'name_th',
        'image',
        'base_unit',
        'display_unit',
        'weight_per_unit',
        'density_g_per_ml',
        'calories_100g',
        'protein_100g',
        'carbs_100g',
        'fat_100g',
        'sugar_100g',
        'sodium_100g',
        'nutrition_source',
        'cost_per_unit',
        'supplier',
        'barcode',
        'notes',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'vendor_id' => 'integer',
            'category_id' => 'integer',
            'weight_per_unit' => 'double',
            'density_g_per_ml' => 'double',
            'calories_100g' => 'double',
            'protein_100g' => 'double',
            'carbs_100g' => 'double',
            'fat_100g' => 'double',
            'sugar_100g' => 'double',
            'sodium_100g' => 'double',
            'cost_per_unit' => 'double',
            'is_active' => 'boolean',
        ];
    }

    protected static function booted()
    {
        static::saved(function ($ingredient) {
            $ingredient->nutrition()->updateOrCreate(
                ['ingredient_id' => $ingredient->id],
                [
                    'calories' => $ingredient->calories_100g ?? 0.00,
                    'protein' => $ingredient->protein_100g ?? 0.00,
                    'carbs' => $ingredient->carbs_100g ?? 0.00,
                    'fat' => $ingredient->fat_100g ?? 0.00,
                    'sugar' => $ingredient->sugar_100g ?? 0.00,
                    'sodium' => $ingredient->sodium_100g ?? 0.00,
                    'serving_size_g' => 100.00,
                ]
            );
        });
    }

    // Dynamic attribute accessors for backward compatibility
    public function getSlugAttribute()
    {
        return Str::slug($this->name);
    }

    public function getDisplayNameAttribute(): string
    {
        $thaiName = trim((string) $this->name_th);

        return $thaiName !== '' ? $thaiName : $this->name;
    }

    public function getUnitAttribute()
    {
        return $this->base_unit;
    }

    public function getDefaultCostAttribute()
    {
        return $this->cost_per_unit ?? 0.00;
    }

    public function recipeItems()
    {
        return $this->hasMany(RecipeIngredient::class, 'ingredient_id');
    }

    public function category()
    {
        return $this->belongsTo(IngredientCategory::class, 'category_id');
    }

    public function vendor()
    {
        return $this->belongsTo(Vendor::class, 'vendor_id');
    }

    public function nutrition()
    {
        return $this->hasOne(IngredientNutrition::class, 'ingredient_id');
    }

    public function aliases()
    {
        return $this->hasMany(IngredientAlias::class, 'ingredient_id');
    }

    public function sourceReferences()
    {
        return $this->hasMany(IngredientSourceReference::class, 'ingredient_id');
    }

    public function primarySourceReference()
    {
        return $this->hasOne(IngredientSourceReference::class, 'ingredient_id')
            ->where('is_primary', true);
    }

    public function nutrientValues()
    {
        return $this->hasMany(IngredientNutrientValue::class, 'ingredient_id');
    }
}
