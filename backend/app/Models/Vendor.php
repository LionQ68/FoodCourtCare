<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Vendor extends Model
{
    use HasFactory;

    protected $fillable = ['user_id', 'name', 'slug', 'description', 'logo', 'phone', 'location', 'opens_at', 'closes_at', 'is_open', 'is_active', 'rating'];

    protected function casts(): array
    {
        return ['is_open' => 'boolean', 'is_active' => 'boolean', 'rating' => 'decimal:2'];
    }

    public function owner() { return $this->belongsTo(User::class, 'user_id'); }
    public function menus() { return $this->hasMany(Menu::class); }
    public function orders() { return $this->hasMany(Order::class); }
    public function queues() { return $this->hasMany(Queue::class); }
    public function reviews() { return $this->hasMany(Review::class); }
}
