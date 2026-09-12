<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class NutritionSource extends Model
{
    use HasFactory;

    protected $fillable = [
        'name',
        'publisher',
        'website',
        'version',
        'published_at',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'published_at' => 'date',
            'is_active' => 'boolean',
        ];
    }

    public function versions()
    {
        return $this->hasMany(FoodVersion::class, 'nutrition_source_id');
    }
}
