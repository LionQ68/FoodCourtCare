<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // 1. reward_points
        Schema::create('reward_points', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->unsignedInteger('current_points')->default(0)->index();
            $table->unsignedInteger('lifetime_points')->default(0);
            $table->unsignedInteger('expired_points')->default(0);
            $table->timestamps();
        });

        // 2. reward_rules
        Schema::create('reward_rules', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('rule_type', 50)->index(); // order_amount, first_order, birthday, daily_login, promotion
            $table->json('condition_json')->nullable();
            $table->integer('points')->default(0);
            $table->boolean('is_active')->default(true)->index();
            $table->integer('priority')->default(0);
            $table->timestamps();
        });

        // 3. reward_transactions
        Schema::create('reward_transactions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('order_id')->nullable()->constrained()->nullOnDelete();
            $table->string('type', 50)->index(); // earn, redeem, expire, adjustment
            $table->integer('points');
            $table->unsignedInteger('balance_after');
            $table->string('description', 255)->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();

            $table->index('created_at');
            $table->index(['user_id', 'created_at']);
            $table->index(['user_id', 'type']);
        });

        // 4. reward_redemptions
        Schema::create('reward_redemptions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('reward_name');
            $table->unsignedInteger('points_used');
            $table->string('coupon_code')->nullable();
            $table->string('status', 50)->default('completed'); // completed, cancelled, pending
            $table->timestamps();

            $table->index('created_at');
            $table->index(['user_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('reward_redemptions');
        Schema::dropIfExists('reward_transactions');
        Schema::dropIfExists('reward_rules');
        Schema::dropIfExists('reward_points');
    }
};
