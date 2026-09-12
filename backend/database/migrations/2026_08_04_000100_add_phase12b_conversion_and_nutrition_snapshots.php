<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('ingredients', function (Blueprint $table) {
            $table->decimal('density_g_per_ml', 12, 6)
                ->nullable()
                ->after('weight_per_unit');
        });

        Schema::table('recipe_ingredients', function (Blueprint $table) {
            $table->decimal('converted_quantity_g', 12, 4)
                ->nullable()
                ->after('unit');
            $table->unique(
                ['recipe_id', 'ingredient_id'],
                'recipe_ingredients_recipe_ingredient_unique'
            );
        });

        Schema::table('order_items', function (Blueprint $table) {
            $table->json('nutrition_snapshot')->nullable()->after('notes');
        });
    }

    public function down(): void
    {
        Schema::table('order_items', function (Blueprint $table) {
            $table->dropColumn('nutrition_snapshot');
        });

        Schema::table('recipe_ingredients', function (Blueprint $table) {
            $table->dropUnique('recipe_ingredients_recipe_ingredient_unique');
            $table->dropColumn('converted_quantity_g');
        });

        Schema::table('ingredients', function (Blueprint $table) {
            $table->dropColumn('density_g_per_ml');
        });
    }
};
