<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // 1. Drop foreign key constraints on the old ingredients table
        Schema::table('ingredients', function (Blueprint $table) {
            if (Schema::hasColumn('ingredients', 'measurement_unit_id')) {
                $table->dropForeign(['measurement_unit_id']);
            }
            if (Schema::hasColumn('ingredients', 'ingredient_category_id')) {
                $table->dropForeign(['ingredient_category_id']);
            }
            if (Schema::hasColumn('ingredients', 'preferred_supplier_id')) {
                $table->dropForeign(['preferred_supplier_id']);
            }
        });

        // 2. Drop old columns and add new columns to ingredients table
        Schema::table('ingredients', function (Blueprint $table) {
            // Drop old columns
            $colsToDrop = [];
            foreach ([
                'slug', 'sku', 'description', 'default_cost',
                'minimum_stock', 'maximum_stock', 'reorder_point',
                'storage_location', 'is_track_inventory', 'is_custom',
                'measurement_unit_id', 'ingredient_category_id', 'preferred_supplier_id',
            ] as $col) {
                if (Schema::hasColumn('ingredients', $col)) {
                    $colsToDrop[] = $col;
                }
            }
            if (! empty($colsToDrop)) {
                $table->dropColumn($colsToDrop);
            }

            // Add new columns
            $table->foreignId('category_id')->after('vendor_id')->constrained('ingredient_categories')->cascadeOnDelete();
            $table->string('image')->nullable()->after('category_id');
            $table->string('base_unit')->after('image');
            $table->string('display_unit')->nullable()->after('base_unit');
            $table->decimal('weight_per_unit', 8, 2)->default(1.00)->after('display_unit');
            $table->decimal('calories_100g', 8, 2)->default(0.00)->after('weight_per_unit');
            $table->decimal('protein_100g', 8, 2)->default(0.00)->after('calories_100g');
            $table->decimal('carbs_100g', 8, 2)->default(0.00)->after('protein_100g');
            $table->decimal('fat_100g', 8, 2)->default(0.00)->after('carbs_100g');
            $table->decimal('sugar_100g', 8, 2)->default(0.00)->after('fat_100g');
            $table->decimal('sodium_100g', 8, 2)->default(0.00)->after('sugar_100g');
            $table->enum('nutrition_source', ['USDA', 'ThaiFDA', 'AI', 'Manual'])->default('Manual')->after('sodium_100g');
            $table->decimal('cost_per_unit', 8, 2)->nullable()->after('nutrition_source');
            $table->string('supplier')->nullable()->after('cost_per_unit');

            if (! Schema::hasColumn('ingredients', 'notes')) {
                $table->text('notes')->nullable()->after('supplier');
            }
        });

        // 3. Create ingredient_aliases table
        Schema::create('ingredient_aliases', function (Blueprint $table) {
            $table->id();
            $table->foreignId('ingredient_id')->constrained('ingredients')->cascadeOnDelete();
            $table->string('alias')->index();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('ingredient_aliases');
    }
};
