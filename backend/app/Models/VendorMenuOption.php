<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class VendorMenuOption extends Model
{
    use HasFactory;

    protected $table = 'vendor_menu_options';

    protected $fillable = [
        'option_group_id',
        'name',
        'price_adjustment',
        'is_default',
        'sort_order',
    ];

    protected function casts(): array
    {
        return [
            'price_adjustment' => 'decimal:2',
            'is_default' => 'boolean',
            'sort_order' => 'integer',
        ];
    }

    public function group()
    {
        return $this->belongsTo(VendorMenuOptionGroup::class, 'option_group_id');
    }
}
