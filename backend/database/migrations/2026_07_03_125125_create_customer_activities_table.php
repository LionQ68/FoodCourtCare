<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('customer_activities', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();

            $table->string('activity_type', 50)->index();
            // login, logout, search, view_menu, view_vendor, favorite, unfavorite,
            // add_cart, remove_cart, checkout, payment, cancel_order, review
            $table->json('payload')->nullable();

            $table->string('ip_address', 45)->nullable();
            $table->string('device', 100)->nullable();
            $table->string('platform', 50)->nullable(); // android, ios, web

            $table->timestamp('created_at')->useCurrent()->index();

            $table->index(['user_id', 'activity_type']);
            $table->index(['user_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('customer_activities');
    }
};
