<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Disease extends Model
{
    use HasFactory;

    protected $fillable = ['name', 'slug', 'description'];

    public function users()
    {
        return $this->belongsToMany(User::class, 'user_diseases')->withPivot([
            'severity',
            'stage_system',
            'stage_code',
            'secondary_stage_code',
            'dialysis_status',
            'clinician_confirmed',
            'clinical_metadata',
            'verified_at',
        ])->withTimestamps();
    }
}
