<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Order extends Model
{
    use HasFactory;

    protected $fillable = ['user_id', 'vendor_id', 'order_number', 'status', 'subtotal', 'tax', 'total', 'notes', 'ordered_at', 'completed_at'];

    protected function casts(): array
    {
        return ['subtotal' => 'decimal:2', 'tax' => 'decimal:2', 'total' => 'decimal:2', 'ordered_at' => 'datetime', 'completed_at' => 'datetime'];
    }

    public function user() { return $this->belongsTo(User::class); }
    public function vendor() { return $this->belongsTo(Vendor::class); }
    public function items() { return $this->hasMany(OrderItem::class); }
    public function statusLogs() { return $this->hasMany(OrderStatusLog::class); }
    public function queue() { return $this->hasOne(Queue::class); }
    public function payment() { return $this->hasOne(Payment::class); }
}
