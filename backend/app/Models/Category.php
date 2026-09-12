<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Category extends Model
{
    use HasFactory;

    protected $fillable = ['name', 'slug', 'description', 'is_active'];

    protected function casts(): array
    {
        return ['is_active' => 'boolean'];
    }

    public function foods()
    {
        return $this->hasMany(Food::class);
    }

    public function menus()
    {
        return $this->hasManyThrough(Menu::class, Food::class, 'category_id', 'food_id');
    }
}
