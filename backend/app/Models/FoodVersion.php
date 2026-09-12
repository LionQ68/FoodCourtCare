<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class FoodVersion extends Model
{
    use HasFactory;

    protected $fillable = [
        'food_id',
        'nutrition_id',
        'nutrition_source_id',
        'version',
        'description',
        'effective_at',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'effective_at' => 'datetime',
            'is_active' => 'boolean',
            'version' => 'integer',
        ];
    }

    public function food()
    {
        return $this->belongsTo(Food::class, 'food_id');
    }

    public function nutrition()
    {
        return $this->belongsTo(Nutrition::class, 'nutrition_id');
    }

    public function source()
    {
        return $this->belongsTo(NutritionSource::class, 'nutrition_source_id');
    }
}
