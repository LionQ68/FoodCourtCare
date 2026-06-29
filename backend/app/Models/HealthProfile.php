<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class HealthProfile extends Model
{
    use HasFactory;

    protected $fillable = ['user_id', 'age', 'weight', 'height', 'bmi', 'notes'];

    protected function casts(): array
    {
        return ['weight' => 'decimal:2', 'height' => 'decimal:2', 'bmi' => 'decimal:2'];
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
