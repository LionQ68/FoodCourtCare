<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Order extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'vendor_id',
        'payment_id',
        'order_number',
        'status',
        'subtotal',
        'tax',
        'total',
        'notes',
        'ordered_at',
        'completed_at',
        'estimated_ready_at',
        'estimated_complete_at',
        'receipt_number',
        'receipt_snapshot',
    ];

    protected function casts(): array
    {
        return [
            'subtotal' => 'decimal:2',
            'tax' => 'decimal:2',
            'total' => 'decimal:2',
            'ordered_at' => 'datetime',
            'completed_at' => 'datetime',
            'estimated_ready_at' => 'datetime',
            'estimated_complete_at' => 'datetime',
            'receipt_snapshot' => 'array',
        ];
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function vendor()
    {
        return $this->belongsTo(Vendor::class);
    }

    public function items()
    {
        return $this->hasMany(OrderItem::class);
    }

    public function statusLogs()
    {
        return $this->hasMany(OrderStatusLog::class);
    }

    public function queue()
    {
        return $this->hasOne(Queue::class);
    }

    public function payment()
    {
        return $this->belongsTo(Payment::class);
    }

    public function review()
    {
        return $this->hasOne(Review::class);
    }

    public function kitchenTickets()
    {
        return $this->hasMany(KitchenTicket::class, 'order_id');
    }

    public function fulfillmentHistories()
    {
        return $this->hasMany(OrderStatusHistory::class)->orderBy('created_at', 'asc');
    }

    public function events()
    {
        return $this->hasMany(OrderEvent::class)->orderBy('created_at', 'asc');
    }

    public function notifications()
    {
        return $this->hasMany(OrderNotification::class)->orderBy('created_at', 'asc');
    }
}
