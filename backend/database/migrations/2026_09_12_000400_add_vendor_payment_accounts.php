<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('vendors', function (Blueprint $table) {
            $table->string('payment_account_name')->nullable();
            $table->string('payment_account_number', 30)->nullable();
            $table->string('payment_bank_code', 3)->nullable();
        });
    }
    public function down(): void
    {
        Schema::table('vendors', fn (Blueprint $table) => $table->dropColumn(['payment_account_name', 'payment_account_number', 'payment_bank_code']));
    }
};
