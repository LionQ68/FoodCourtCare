<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class VendorMenuImage extends Model
{
    use HasFactory;

    protected $table = 'vendor_menu_images';

    protected $fillable = ['vendor_menu_id', 'image', 'is_primary', 'sort_order'];

    protected function casts(): array
    {
        return ['is_primary' => 'boolean'];
    }

    public function vendorMenu()
    {
        return $this->belongsTo(VendorMenu::class);
    }
}
