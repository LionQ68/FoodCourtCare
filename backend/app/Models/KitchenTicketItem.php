<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class KitchenTicketItem extends Model
{
    use HasFactory;

    protected $table = 'kitchen_ticket_items';

    protected $fillable = [
        'ticket_id',
        'order_item_id',
        'vendor_menu_id',
        'quantity',
        'station_status',
        'notes',
    ];

    protected function casts(): array
    {
        return [
            'quantity' => 'integer',
        ];
    }

    public function ticket()
    {
        return $this->belongsTo(KitchenTicket::class, 'ticket_id');
    }

    public function orderItem()
    {
        return $this->belongsTo(OrderItem::class, 'order_item_id');
    }

    public function vendorMenu()
    {
        return $this->belongsTo(VendorMenu::class, 'vendor_menu_id');
    }
}
