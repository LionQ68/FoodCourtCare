<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Nutrition extends Model
{
    use HasFactory;

    protected $table = 'nutritions';

    protected $fillable = ['calories', 'protein', 'carbs', 'fat', 'sugar', 'sodium'];

    protected function casts(): array
    {
        return [
            'protein' => 'decimal:2',
            'carbs' => 'decimal:2',
            'fat' => 'decimal:2',
            'sugar' => 'decimal:2',
            'sodium' => 'decimal:2',
        ];
    }

    public function foodVersion()
    {
        return $this->hasOne(FoodVersion::class, 'nutrition_id');
    }

    public function food()
    {
        return $this->hasOneThrough(
            Food::class,
            FoodVersion::class,
            'nutrition_id', // Foreign key on FoodVersion table
            'id',           // Foreign key on Food table
            'id',           // Local key on Nutrition table
            'food_id'       // Local key on FoodVersion table
        );
    }
}
