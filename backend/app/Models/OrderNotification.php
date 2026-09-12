<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class OrderNotification extends Model
{
    use HasFactory;

    protected $table = 'order_notifications';

    protected $fillable = [
        'order_id',
        'user_id',
        'vendor_id',
        'channel',
        'push',
        'email',
        'sms',
        'in_app',
        'title',
        'body',
        'payload',
        'status',
        'sent_at',
        'read_at',
    ];

    protected function casts(): array
    {
        return [
            'push' => 'boolean',
            'email' => 'boolean',
            'sms' => 'boolean',
            'in_app' => 'boolean',
            'payload' => 'array',
            'sent_at' => 'datetime',
            'read_at' => 'datetime',
        ];
    }

    public function order()
    {
        return $this->belongsTo(Order::class);
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function vendor()
    {
        return $this->belongsTo(Vendor::class);
    }
}
