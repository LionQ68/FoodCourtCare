<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CheckoutItem extends Model
{
    use HasFactory;

    protected $table = 'checkout_items';

    protected $fillable = [
        'checkout_session_id',
        'vendor_menu_id',
        'menu_snapshot',
        'selected_options',
        'quantity',
        'unit_price',
        'subtotal',
        'notes',
    ];

    protected function casts(): array
    {
        return [
            'menu_snapshot' => 'array',
            'selected_options' => 'array',
            'quantity' => 'integer',
            'unit_price' => 'decimal:2',
            'subtotal' => 'decimal:2',
        ];
    }

    public function session()
    {
        return $this->belongsTo(CheckoutSession::class, 'checkout_session_id');
    }

    public function vendorMenu()
    {
        return $this->belongsTo(VendorMenu::class, 'vendor_menu_id');
    }
}
