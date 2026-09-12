<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class VendorMenuOptionGroup extends Model
{
    use HasFactory;

    protected $table = 'vendor_menu_option_groups';

    protected $fillable = [
        'vendor_menu_id',
        'name',
        'selection_type',
        'minimum',
        'maximum',
        'sort_order',
    ];

    protected function casts(): array
    {
        return [
            'minimum' => 'integer',
            'maximum' => 'integer',
            'sort_order' => 'integer',
        ];
    }

    public function vendorMenu()
    {
        return $this->belongsTo(VendorMenu::class, 'vendor_menu_id');
    }

    public function options()
    {
        return $this->hasMany(VendorMenuOption::class, 'option_group_id')->orderBy('sort_order');
    }
}
