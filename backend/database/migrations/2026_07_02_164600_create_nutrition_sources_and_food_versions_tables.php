<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('nutrition_sources', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('publisher')->nullable();
            $table->string('website')->nullable();
            $table->string('version')->nullable();
            $table->date('published_at')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::create('food_versions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('food_id')->constrained('foods')->cascadeOnDelete();
            $table->foreignId('nutrition_id')->nullable()->constrained('nutritions')->nullOnDelete();
            $table->foreignId('nutrition_source_id')->nullable()->constrained('nutrition_sources')->nullOnDelete();
            $table->integer('version');
            $table->text('description')->nullable();
            $table->timestamp('effective_at')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        // Seed sources in migration so we have records for migrating data
        $now = now();
        $sourceId = DB::table('nutrition_sources')->insertGetId([
            'name' => 'Manual',
            'is_active' => true,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        DB::table('nutrition_sources')->insert([
            ['name' => 'ThaiFCD', 'is_active' => true, 'created_at' => $now, 'updated_at' => $now],
            ['name' => 'USDA', 'is_active' => true, 'created_at' => $now, 'updated_at' => $now],
            ['name' => 'AI Estimate', 'is_active' => true, 'created_at' => $now, 'updated_at' => $now],
        ]);

        // Migrate existing nutritions
        $nutritions = DB::table('nutritions')->get();
        foreach ($nutritions as $nutrition) {
            if ($nutrition->food_id) {
                DB::table('food_versions')->insert([
                    'food_id' => $nutrition->food_id,
                    'nutrition_id' => $nutrition->id,
                    'nutrition_source_id' => $sourceId,
                    'version' => 1,
                    'is_active' => true,
                    'created_at' => $now,
                    'updated_at' => $now,
                ]);
            }
        }

        // Migrate existing foods that do not have nutrition
        $foods = DB::table('foods')->get();
        foreach ($foods as $food) {
            $hasVersion = DB::table('food_versions')->where('food_id', $food->id)->exists();
            if (! $hasVersion) {
                DB::table('food_versions')->insert([
                    'food_id' => $food->id,
                    'nutrition_id' => null,
                    'nutrition_source_id' => $sourceId,
                    'version' => 1,
                    'is_active' => true,
                    'created_at' => $now,
                    'updated_at' => $now,
                ]);
            }
        }

        // Modify nutritions table to remove food_id
        Schema::table('nutritions', function (Blueprint $table) {
            $table->dropForeign(['food_id']);
            $table->dropColumn('food_id');
        });
    }

    public function down(): void
    {
        Schema::table('nutritions', function (Blueprint $table) {
            $table->foreignId('food_id')->nullable()->constrained('foods')->cascadeOnDelete();
        });

        // Reverse the migration by copying food_id back
        $versions = DB::table('food_versions')->whereNotNull('nutrition_id')->get();
        foreach ($versions as $version) {
            DB::table('nutritions')
                ->where('id', $version->nutrition_id)
                ->update(['food_id' => $version->food_id]);
        }

        Schema::dropIfExists('food_versions');
        Schema::dropIfExists('nutrition_sources');
    }
};
