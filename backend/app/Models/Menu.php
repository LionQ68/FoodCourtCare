<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Menu extends Model
{
    use HasFactory;

    protected $fillable = ['vendor_id', 'category_id', 'name', 'slug', 'description', 'image', 'price', 'cook_time_minutes', 'is_recommended', 'is_available'];

    protected function casts(): array
    {
        return ['price' => 'decimal:2', 'is_recommended' => 'boolean', 'is_available' => 'boolean'];
    }

    public function vendor() { return $this->belongsTo(Vendor::class); }
    public function category() { return $this->belongsTo(Category::class); }
    public function nutrition() { return $this->hasOne(Nutrition::class); }
    public function tasteTags() { return $this->belongsToMany(TasteTag::class, 'menu_tastes')->withTimestamps(); }
    public function allergens() { return $this->belongsToMany(Allergen::class, 'menu_allergens')->withTimestamps(); }
    public function orderItems() { return $this->hasMany(OrderItem::class); }
    public function favorites() { return $this->hasMany(Favorite::class); }
    public function reviews() { return $this->hasMany(Review::class); }
    public function recommendations() { return $this->hasMany(Recommendation::class); }
}
