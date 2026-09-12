<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('customer_profiles', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->foreignId('favorite_category_id')->nullable()->constrained('categories')->nullOnDelete();

            // Demographics
            $table->date('birthday')->nullable();
            $table->enum('gender', ['male', 'female', 'other', 'prefer_not_to_say'])->nullable();
            $table->string('preferred_language', 10)->default('th');
            $table->string('preferred_payment_method', 50)->nullable();
            $table->enum('preferred_meal_time', ['breakfast', 'lunch', 'dinner', 'snack', 'late_night'])->nullable();

            // Purchase Stats
            $table->decimal('average_order_value', 10, 2)->default(0);
            $table->decimal('average_orders_per_month', 8, 2)->default(0);
            $table->decimal('lifetime_spending', 12, 2)->default(0);
            $table->unsignedInteger('lifetime_orders')->default(0);
            $table->timestamp('last_order_at')->nullable();

            // Scoring & Loyalty
            $table->decimal('customer_score', 5, 2)->default(0)->index();
            $table->enum('loyalty_level', ['bronze', 'silver', 'gold', 'platinum', 'diamond'])
                ->default('bronze')->index();

            // Behavioral signals (JSON for flexibility)
            $table->json('favorite_cuisines')->nullable();
            $table->json('favorite_vendors')->nullable();
            $table->json('favorite_taste_tags')->nullable();
            $table->json('segments')->nullable();

            // Preferences
            $table->boolean('healthy_preference')->default(false);
            $table->boolean('spicy_preference')->default(false);
            $table->boolean('vegetarian_preference')->default(false);

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('customer_profiles');
    }
};
