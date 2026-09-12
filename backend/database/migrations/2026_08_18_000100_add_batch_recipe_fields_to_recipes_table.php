<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('recipes', function (Blueprint $table) {
            $table->string('recipe_type', 20)
                ->default('per_serving')
                ->after('description');
            $table->unsignedInteger('yield_servings')
                ->default(1)
                ->after('recipe_type');
            $table->decimal('cooked_batch_weight_g', 12, 4)
                ->nullable()
                ->after('yield_servings');
        });
    }

    public function down(): void
    {
        Schema::table('recipes', function (Blueprint $table) {
            $table->dropColumn([
                'recipe_type',
                'yield_servings',
                'cooked_batch_weight_g',
            ]);
        });
    }
};
