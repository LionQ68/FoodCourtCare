<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ManualMeal extends Model
{
    protected $guarded = ['id'];

    protected $casts = ['nutrition_snapshot' => 'array', 'quantity' => 'float'];

    public function totals(): array
    {
        $snapshot = $this->nutrition_snapshot ?? [];

        return collect([
            'energy' => $snapshot['energy'] ?? $snapshot['calories'] ?? 0,
            'protein' => $snapshot['protein'] ?? 0,
            'carbohydrate' => $snapshot['carbohydrate'] ?? $snapshot['carbs'] ?? 0,
            'fat' => $snapshot['fat'] ?? 0,
            'sugar' => $snapshot['sugar'] ?? 0,
            'sodium' => $snapshot['sodium'] ?? 0,
        ])->map(fn ($value) => round((float) $value * $this->quantity, 2))->all();
    }
}
