<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Queue extends Model
{
    use HasFactory;

    protected $fillable = ['order_id', 'vendor_id', 'queue_number', 'status', 'estimated_wait_minutes', 'called_at', 'served_at'];

    protected function casts(): array
    {
        return ['called_at' => 'datetime', 'served_at' => 'datetime'];
    }

    public function order()
    {
        return $this->belongsTo(Order::class);
    }

    public function vendor()
    {
        return $this->belongsTo(Vendor::class);
    }

    public function logs()
    {
        return $this->hasMany(QueueLog::class);
    }
}
