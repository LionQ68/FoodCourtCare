<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class VendorMenu extends Model
{
    use HasFactory, SoftDeletes;

    protected $table = 'vendor_menus';

    protected $fillable = [
        'vendor_id',
        'food_id',
        'price',
        'cook_time_minutes',
        'is_available',
        'status',
        'approval_status',
        'is_recommended',
        'image',
        'special_note',
        'stock',
        'daily_limit',
    ];

    protected static function booted(): void
    {
        static::saving(function (VendorMenu $menu): void {
            if (in_array($menu->approval_status, ['pending', 'rejected'], true)) {
                $menu->is_available = false;
            }
        });
    }

    protected function casts(): array
    {
        return [
            'price' => 'decimal:2',
            'is_recommended' => 'boolean',
            'is_available' => 'boolean',
        ];
    }

    public function vendor()
    {
        return $this->belongsTo(Vendor::class);
    }

    public function food()
    {
        return $this->belongsTo(Food::class, 'food_id');
    }

    public function category()
    {
        return $this->hasOneThrough(Category::class, Food::class, 'id', 'id', 'food_id', 'category_id');
    }

    public function nutrition()
    {
        return $this->hasOneThrough(
            Nutrition::class,
            FoodVersion::class,
            'food_id',       // Foreign key on FoodVersion table
            'id',            // Foreign key on Nutrition table
            'food_id',       // Local key on VendorMenu table
            'nutrition_id'   // Local key on FoodVersion table
        )->where('food_versions.is_active', true);
    }

    public function allergens()
    {
        return $this->belongsToMany(Allergen::class, 'food_allergens', 'food_id', 'allergen_id', 'food_id', 'id')->withTimestamps();
    }

    public function tasteTags()
    {
        return $this->belongsToMany(TasteTag::class, 'food_tastes', 'food_id', 'taste_tag_id', 'food_id', 'id')->withTimestamps();
    }

    public function images()
    {
        return $this->hasMany(VendorMenuImage::class, 'vendor_menu_id');
    }

    public function orderItems()
    {
        return $this->hasMany(OrderItem::class, 'vendor_menu_id');
    }

    public function favorites()
    {
        return $this->hasMany(Favorite::class, 'vendor_menu_id');
    }

    public function reviews()
    {
        return $this->hasMany(Review::class, 'vendor_menu_id');
    }

    /**
     * Batch recipes are prepared in advance and only need to be portioned.
     */
    public function isReadyToServe(): bool
    {
        $food = $this->relationLoaded('food') ? $this->food : $this->food()->first();
        if (! $food) {
            return false;
        }

        $recipe = $food->relationLoaded('activeRecipe')
            ? $food->activeRecipe
            : $food->activeRecipe()->first();

        return $recipe?->recipe_type === 'batch';
    }

    public function recommendations()
    {
        return $this->hasMany(Recommendation::class, 'vendor_menu_id');
    }

    public function optionGroups()
    {
        return $this->hasMany(VendorMenuOptionGroup::class, 'vendor_menu_id')->orderBy('sort_order');
    }

    public function kitchenStations()
    {
        return $this->belongsToMany(KitchenStation::class, 'vendor_menu_station', 'vendor_menu_id', 'kitchen_station_id');
    }
}
