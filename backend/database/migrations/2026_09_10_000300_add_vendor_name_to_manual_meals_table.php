<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('manual_meals', function (Blueprint $table) {
            $table->string('vendor_name')->nullable()->after('name');
        });

        DB::table('manual_meals')
            ->join('vendor_menus', 'vendor_menus.id', '=', 'manual_meals.menu_id')
            ->join('vendors', 'vendors.id', '=', 'vendor_menus.vendor_id')
            ->select('manual_meals.id', 'vendors.name')
            ->orderBy('manual_meals.id')
            ->get()
            ->each(fn ($row) => DB::table('manual_meals')
                ->where('id', $row->id)
                ->update(['vendor_name' => $row->name]));
    }

    public function down(): void
    {
        Schema::table('manual_meals', function (Blueprint $table) {
            $table->dropColumn('vendor_name');
        });
    }
};
