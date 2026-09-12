<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Allergen extends Model
{
    use HasFactory;

    protected $fillable = ['name', 'slug', 'description'];

    public function users()
    {
        return $this->belongsToMany(User::class, 'user_allergies')->withPivot('severity')->withTimestamps();
    }

    public function menus()
    {
        return $this->belongsToMany(Menu::class, 'food_allergens', 'allergen_id', 'food_id', 'id', 'food_id')->withTimestamps();
    }
}
