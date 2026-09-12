<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // 1. Alter ingredients table
        Schema::table('ingredients', function (Blueprint $table) {
            $table->boolean('is_custom')->default(false)->after('is_active');
            $table->foreignId('vendor_id')->nullable()->after('is_custom')->constrained('vendors')->nullOnDelete();
        });

        // 2. Create ingredient_nutritions table
        Schema::create('ingredient_nutritions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('ingredient_id')->unique()->constrained('ingredients')->cascadeOnDelete();
            $table->decimal('calories', 8, 2)->default(0.00); // kcal
            $table->decimal('protein', 8, 2)->default(0.00); // g
            $table->decimal('carbs', 8, 2)->default(0.00); // g
            $table->decimal('fat', 8, 2)->default(0.00); // g
            $table->decimal('sugar', 8, 2)->default(0.00); // g
            $table->decimal('sodium', 8, 2)->default(0.00); // mg
            $table->decimal('serving_size_g', 8, 2)->default(100.00); // per 100g
            $table->timestamps();
        });

        // 3. Create nutrition_references table
        Schema::create('nutrition_references', function (Blueprint $table) {
            $table->id();
            $table->string('name')->index();
            $table->string('category')->nullable();
            $table->decimal('calories', 8, 2)->default(0.00);
            $table->decimal('protein', 8, 2)->default(0.00);
            $table->decimal('carbs', 8, 2)->default(0.00);
            $table->decimal('fat', 8, 2)->default(0.00);
            $table->decimal('sugar', 8, 2)->default(0.00);
            $table->decimal('sodium', 8, 2)->default(0.00);
            $table->json('aliases')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('nutrition_references');
        Schema::dropIfExists('ingredient_nutritions');

        Schema::table('ingredients', function (Blueprint $table) {
            $table->dropForeign(['vendor_id']);
            $table->dropColumn(['is_custom', 'vendor_id']);
        });
    }
};
