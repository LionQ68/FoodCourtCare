<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class KitchenTicket extends Model
{
    use HasFactory;

    protected $table = 'kitchen_tickets';

    protected $fillable = [
        'order_id',
        'vendor_id',
        'queue_number',
        'status',
        'priority',
        'estimated_minutes',
        'started_at',
        'finished_at',
        'served_at',
        'notes',
    ];

    protected function casts(): array
    {
        return [
            'started_at' => 'datetime',
            'finished_at' => 'datetime',
            'served_at' => 'datetime',
            'estimated_minutes' => 'integer',
        ];
    }

    public function order()
    {
        return $this->belongsTo(Order::class, 'order_id');
    }

    public function vendor()
    {
        return $this->belongsTo(Vendor::class, 'vendor_id');
    }

    public function items()
    {
        return $this->hasMany(KitchenTicketItem::class, 'ticket_id');
    }
}
