<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('kitchen_metrics', function (Blueprint $table) {
            $table->id();
            $table->foreignId('vendor_id')->constrained('vendors')->onDelete('cascade');
            $table->date('date');
            $table->integer('orders_count')->default(0);
            $table->integer('served_count')->default(0);
            $table->integer('cancelled_count')->default(0);
            $table->decimal('average_wait_time', 8, 2)->default(0);
            $table->decimal('average_cook_time', 8, 2)->default(0);
            $table->decimal('average_queue_time', 8, 2)->default(0);
            $table->integer('peak_hour')->nullable();
            $table->timestamps();

            $table->index(['vendor_id', 'date']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('kitchen_metrics');
    }
};
