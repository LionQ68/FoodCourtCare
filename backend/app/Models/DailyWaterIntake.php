<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class DailyWaterIntake extends Model
{
    use HasFactory;

    protected $fillable = ['user_id', 'date', 'current', 'goal'];

    protected function casts(): array
    {
        return [
            'date' => 'date',
            'current' => 'integer',
            'goal' => 'integer',
        ];
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
