<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CheckoutSession extends Model
{
    use HasFactory;

    protected $table = 'checkout_sessions';

    protected $fillable = [
        'uuid',
        'user_id',
        'subtotal',
        'discount',
        'service_charge',
        'vat',
        'grand_total',
        'promotion_snapshot',
        'pricing_snapshot',
        'status',
        'expires_at',
    ];

    protected function casts(): array
    {
        return [
            'subtotal' => 'decimal:2',
            'discount' => 'decimal:2',
            'service_charge' => 'decimal:2',
            'vat' => 'decimal:2',
            'grand_total' => 'decimal:2',
            'promotion_snapshot' => 'array',
            'pricing_snapshot' => 'array',
            'expires_at' => 'datetime',
        ];
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function items()
    {
        return $this->hasMany(CheckoutItem::class, 'checkout_session_id');
    }
}
