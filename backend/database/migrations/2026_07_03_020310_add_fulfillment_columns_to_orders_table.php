<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            $table->timestamp('estimated_ready_at')->nullable()->after('completed_at');
            $table->timestamp('estimated_complete_at')->nullable()->after('estimated_ready_at');
            $table->string('receipt_number')->nullable()->after('estimated_complete_at');
            $table->json('receipt_snapshot')->nullable()->after('receipt_number');
        });
    }

    public function down(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            $table->dropColumn(['estimated_ready_at', 'estimated_complete_at', 'receipt_number', 'receipt_snapshot']);
        });
    }
};
