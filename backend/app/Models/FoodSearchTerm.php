<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class FoodSearchTerm extends Model
{
    protected $fillable = ['food_id', 'term', 'term_type', 'weight'];

    protected function casts(): array
    {
        return ['weight' => 'decimal:2'];
    }

    public function food()
    {
        return $this->belongsTo(Food::class);
    }
}
