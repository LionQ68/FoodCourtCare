<?php

namespace App\Models;

use App\Services\MenuSearchIndexer;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Schema;

class Food extends Model
{
    use HasFactory;

    protected $table = 'foods';

    protected $fillable = ['category_id', 'name', 'slug', 'description', 'default_image'];

    protected static function booted(): void
    {
        static::saved(function (Food $food): void {
            if (Schema::hasTable('food_search_terms')) {
                app(MenuSearchIndexer::class)->index($food);
            }
        });
    }

    public function category()
    {
        return $this->belongsTo(Category::class);
    }

    public function nutrition()
    {
        return $this->hasOneThrough(
            Nutrition::class,
            FoodVersion::class,
            'food_id',       // Foreign key on FoodVersion table
            'id',            // Foreign key on Nutrition table
            'id',            // Local key on Food table
            'nutrition_id'   // Local key on FoodVersion table
        )->where('food_versions.is_active', true);
    }

    public function versions()
    {
        return $this->hasMany(FoodVersion::class, 'food_id');
    }

    public function activeVersion()
    {
        return $this->hasOne(FoodVersion::class, 'food_id')->where('is_active', true);
    }

    public function recipes()
    {
        return $this->hasMany(Recipe::class, 'food_id');
    }

    public function activeRecipe()
    {
        return $this->hasOne(Recipe::class, 'food_id')->where('is_active', true);
    }

    public function allergens()
    {
        return $this->belongsToMany(Allergen::class, 'food_allergens')->withTimestamps();
    }

    public function tasteTags()
    {
        return $this->belongsToMany(TasteTag::class, 'food_tastes')->withTimestamps();
    }

    public function images()
    {
        return $this->hasMany(FoodImage::class, 'food_id');
    }

    public function vendorMenus()
    {
        return $this->hasMany(VendorMenu::class, 'food_id');
    }

    public function searchTerms()
    {
        return $this->hasMany(FoodSearchTerm::class, 'food_id');
    }
}
