<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class KitchenStation extends Model
{
    use HasFactory;

    protected $table = 'kitchen_stations';

    protected $fillable = ['name', 'description', 'is_active'];

    protected function casts(): array
    {
        return [
            'is_active' => 'boolean',
        ];
    }

    public function vendorMenus()
    {
        return $this->belongsToMany(VendorMenu::class, 'vendor_menu_station', 'kitchen_station_id', 'vendor_menu_id');
    }
}
