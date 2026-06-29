<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Nutrition extends Model
{
    use HasFactory;

    protected $table = 'nutritions';

    protected $fillable = ['menu_id', 'calories', 'protein', 'carbs', 'fat', 'sugar', 'sodium'];

    protected function casts(): array
    {
        return ['protein' => 'decimal:2', 'carbs' => 'decimal:2', 'fat' => 'decimal:2', 'sugar' => 'decimal:2', 'sodium' => 'decimal:2'];
    }

    public function menu() { return $this->belongsTo(Menu::class); }
}
