<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('vendor_menus', function (Blueprint $table) {
            // Existing menus remain approved; vendor submissions explicitly start pending.
            $table->string('approval_status')->default('approved')->index();
        });
    }

    public function down(): void
    {
        Schema::table('vendor_menus', fn (Blueprint $table) => $table->dropColumn('approval_status'));
    }
};
