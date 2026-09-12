<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CartItem extends Model
{
    use HasFactory;

    protected $table = 'cart_items';

    protected $fillable = [
        'user_id',
        'vendor_menu_id',
        'quantity',
        'unit_price',
        'subtotal',
        'note',
        'selected_options',
        'menu_snapshot',
    ];

    protected function casts(): array
    {
        return [
            'quantity' => 'integer',
            'unit_price' => 'decimal:2',
            'subtotal' => 'decimal:2',
            'selected_options' => 'array',
            'menu_snapshot' => 'array',
        ];
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function vendorMenu()
    {
        return $this->belongsTo(VendorMenu::class, 'vendor_menu_id');
    }
}
