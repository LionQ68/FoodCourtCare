<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class OrderItem extends Model
{
    use HasFactory;

    protected $fillable = ['order_id', 'vendor_menu_id', 'quantity', 'unit_price', 'total_price', 'notes', 'nutrition_snapshot'];

    protected function casts(): array
    {
        return [
            'unit_price' => 'decimal:2',
            'total_price' => 'decimal:2',
            'nutrition_snapshot' => 'array',
        ];
    }

    public function order()
    {
        return $this->belongsTo(Order::class);
    }

    public function menu()
    {
        return $this->belongsTo(VendorMenu::class, 'vendor_menu_id');
    }

    public function kitchenTicketItem()
    {
        return $this->hasOne(KitchenTicketItem::class, 'order_item_id');
    }
}
