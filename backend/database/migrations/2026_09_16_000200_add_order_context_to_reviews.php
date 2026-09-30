<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('reviews', function (Blueprint $table) {
            $table->foreignId('order_id')
                ->nullable()
                ->after('user_id')
                ->constrained('orders')
                ->cascadeOnDelete();
            $table->softDeletes();
            $table->unique('order_id');
            $table->index(['vendor_id', 'rating']);
        });
    }

    public function down(): void
    {
        Schema::table('reviews', function (Blueprint $table) {
            $table->dropIndex(['vendor_id', 'rating']);
            $table->dropUnique(['order_id']);
            $table->dropConstrainedForeignId('order_id');
            $table->dropSoftDeletes();
        });
    }
};
