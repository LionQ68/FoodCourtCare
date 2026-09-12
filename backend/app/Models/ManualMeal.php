<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ManualMeal extends Model
{
    protected $guarded = ['id'];

    protected $casts = ['nutrition_snapshot' => 'array', 'quantity' => 'float'];

    public function totals(): array
    {
        return array_map(fn ($value) => round($value * $this->quantity, 2), $this->nutrition_snapshot);
    }
}
