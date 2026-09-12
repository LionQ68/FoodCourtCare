<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class TasteTag extends Model
{
    use HasFactory;

    protected $fillable = ['name', 'slug'];

    public function menus()
    {
        return $this->belongsToMany(Menu::class, 'food_tastes', 'taste_tag_id', 'food_id', 'id', 'food_id')->withTimestamps();
    }
}
