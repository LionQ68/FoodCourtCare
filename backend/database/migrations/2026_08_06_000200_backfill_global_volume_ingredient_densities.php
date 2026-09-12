<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    private const DENSITIES = [
        'Cooking Oil' => 0.906667,
        'Soy Sauce' => 1.066667,
        'Fish Sauce' => 1.066667,
        'Oyster Sauce' => 1.066667,
        'Milk' => 1.016667,
    ];

    public function up(): void
    {
        foreach (self::DENSITIES as $name => $density) {
            DB::table('ingredients')
                ->whereNull('vendor_id')
                ->where('name', $name)
                ->where('base_unit', 'ml')
                ->where(function ($query) {
                    $query->whereNull('density_g_per_ml')
                        ->orWhere('density_g_per_ml', '<=', 0);
                })
                ->update(['density_g_per_ml' => $density]);
        }
    }

    public function down(): void
    {
        foreach (self::DENSITIES as $name => $density) {
            DB::table('ingredients')
                ->whereNull('vendor_id')
                ->where('name', $name)
                ->where('base_unit', 'ml')
                ->where('density_g_per_ml', $density)
                ->update(['density_g_per_ml' => null]);
        }
    }
};
