<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('nutrient_definitions', function (Blueprint $table) {
            $table->id();
            $table->string('code', 64)->unique();
            $table->string('name');
            $table->string('name_th');
            $table->string('unit', 32);
            $table->unsignedSmallInteger('sort_order');
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::create('ingredient_nutrient_values', function (Blueprint $table) {
            $table->id();
            $table->foreignId('ingredient_id')->constrained('ingredients')->cascadeOnDelete();
            $table->foreignId('nutrient_definition_id')->constrained('nutrient_definitions')->restrictOnDelete();
            $table->foreignId('source_reference_id')->nullable()->constrained('ingredient_source_references')->nullOnDelete();
            $table->decimal('value', 14, 4)->nullable();
            $table->string('status', 32)->default('not_analysed');
            $table->string('source_nutrient_code', 64)->nullable();
            $table->timestamps();

            $table->unique(['ingredient_id', 'nutrient_definition_id'], 'ingredient_nutrient_unique');
            $table->index(['ingredient_id', 'status']);
        });

        $now = now();
        foreach (config('thaifcd.nutrients', []) as $index => $nutrient) {
            DB::table('nutrient_definitions')->updateOrInsert(
                ['code' => $nutrient['code']],
                [
                    'name' => $nutrient['name'],
                    'name_th' => $nutrient['name_th'],
                    'unit' => $nutrient['unit'],
                    'sort_order' => $index + 1,
                    'is_active' => true,
                    'created_at' => $now,
                    'updated_at' => $now,
                ]
            );
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('ingredient_nutrient_values');
        Schema::dropIfExists('nutrient_definitions');
    }
};
