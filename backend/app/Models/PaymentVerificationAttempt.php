<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class PaymentVerificationAttempt extends Model
{
    use HasFactory;

    protected $fillable = [
        'payment_id',
        'uploaded_by',
        'slip_path',
        'original_name',
        'mime_type',
        'file_size',
        'file_hash',
        'provider',
        'status',
        'transaction_reference',
        'detected_amount',
        'transferred_at',
        'sender_name',
        'receiver_name',
        'receiver_account',
        'rejection_code',
        'rejection_reason',
        'provider_payload',
        'verified_at',
    ];

    protected function casts(): array
    {
        return [
            'detected_amount' => 'decimal:2',
            'transferred_at' => 'datetime',
            'provider_payload' => 'array',
            'verified_at' => 'datetime',
        ];
    }

    public function payment()
    {
        return $this->belongsTo(Payment::class);
    }

    public function uploader()
    {
        return $this->belongsTo(User::class, 'uploaded_by');
    }
}
