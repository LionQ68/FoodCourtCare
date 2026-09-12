<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('vendor_menus', function (Blueprint $table) {
            $table->string('status')->default('active')->after('is_available'); // active, inactive, hidden
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('vendor_menus', function (Blueprint $table) {
            $table->dropColumn('status');
        });
    }
};
