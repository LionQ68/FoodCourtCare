<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Payment extends Model
{
    use HasFactory;

    protected $table = 'payments';

    protected $fillable = [
        'order_id',
        'checkout_session_id',
        'vendor_id',
        'provider',
        'provider_reference',
        'payment_method',
        'status',
        'amount',
        'currency',
        'paid_at',
        'raw_payload',
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'decimal:2',
            'paid_at' => 'datetime',
            'raw_payload' => 'array',
        ];
    }

    public function order()
    {
        return $this->belongsTo(Order::class);
    }

    public function orders()
    {
        return $this->hasMany(Order::class);
    }

    public function vendor()
    {
        return $this->belongsTo(Vendor::class);
    }

    public function verificationAttempts()
    {
        return $this->hasMany(PaymentVerificationAttempt::class)->latest();
    }

    public function verifiedAttempt()
    {
        return $this->hasOne(PaymentVerificationAttempt::class)
            ->where('status', 'verified')
            ->latestOfMany();
    }

    public function checkoutSession()
    {
        return $this->belongsTo(CheckoutSession::class, 'checkout_session_id');
    }
}
