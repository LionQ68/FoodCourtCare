<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class Vendor extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = ['user_id', 'name', 'slug', 'description', 'logo', 'phone', 'opens_at', 'closes_at', 'is_open', 'is_active', 'rating', 'category_id', 'status', 'cover_image', 'payment_qr', 'payment_account_name', 'payment_account_number', 'payment_bank_code', 'building', 'booth_number', 'rejection_note'];

    protected function casts(): array
    {
        return ['is_open' => 'boolean', 'is_active' => 'boolean', 'rating' => 'decimal:2'];
    }

    public function owner()
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function category()
    {
        return $this->belongsTo(Category::class);
    }

    public function menus()
    {
        return $this->hasMany(Menu::class);
    }

    public function vendorMenus()
    {
        return $this->hasMany(VendorMenu::class);
    }

    public function orders()
    {
        return $this->hasMany(Order::class);
    }

    public function queues()
    {
        return $this->hasMany(Queue::class);
    }

    public function reviews()
    {
        return $this->hasMany(Review::class);
    }

    public function favoriteVendors()
    {
        return $this->hasMany(FavoriteVendor::class);
    }

    public function kitchenTickets()
    {
        return $this->hasMany(KitchenTicket::class, 'vendor_id');
    }

    public function kitchenMetrics()
    {
        return $this->hasMany(KitchenMetric::class, 'vendor_id');
    }
}
