<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class AdminAnnouncement extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = ['admin_id', 'target_role', 'title', 'message'];

    public function admin()
    {
        return $this->belongsTo(User::class, 'admin_id');
    }

    public function notifications()
    {
        return $this->hasMany(Notification::class);
    }
}
