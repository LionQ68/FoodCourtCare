<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('nutrition_sources', function (Blueprint $table) {
            $table->string('code', 40)->nullable()->after('id');
        });

        $now = now();
        $sources = [
            'Manual' => ['code' => 'MANUAL', 'publisher' => null, 'website' => null],
            'ThaiFCD' => [
                'code' => 'THAIFCD',
                'publisher' => 'Institute of Nutrition, Mahidol University',
                'website' => 'https://inmu.mahidol.ac.th/thaifcd/',
            ],
            'USDA' => [
                'code' => 'USDA_FDC',
                'publisher' => 'USDA Agricultural Research Service',
                'website' => 'https://fdc.nal.usda.gov/',
            ],
            'ThaiFDA' => [
                'code' => 'THAI_FDA',
                'publisher' => 'Thai Food and Drug Administration',
                'website' => 'https://food.fda.moph.go.th/',
            ],
            'AI Estimate' => ['code' => 'AI_ESTIMATE', 'publisher' => null, 'website' => null],
        ];

        foreach ($sources as $name => $attributes) {
            $existing = DB::table('nutrition_sources')->where('name', $name)->first();
            if ($existing) {
                DB::table('nutrition_sources')->where('id', $existing->id)->update([
                    ...$attributes,
                    'updated_at' => $now,
                ]);
            } else {
                DB::table('nutrition_sources')->insert([
                    'name' => $name,
                    ...$attributes,
                    'is_active' => true,
                    'created_at' => $now,
                    'updated_at' => $now,
                ]);
            }
        }

        Schema::table('nutrition_sources', function (Blueprint $table) {
            $table->unique('code', 'nutrition_sources_code_unique');
        });

        Schema::create('ingredient_source_references', function (Blueprint $table) {
            $table->id();
            $table->foreignId('ingredient_id')->constrained('ingredients')->cascadeOnDelete();
            $table->foreignId('nutrition_source_id')->constrained('nutrition_sources')->restrictOnDelete();
            $table->string('source_record_id', 120);
            $table->string('reference_name');
            $table->string('reference_name_th')->nullable();
            $table->string('dataset_name')->nullable();
            $table->string('dataset_version')->nullable();
            $table->text('source_url')->nullable();
            $table->decimal('reference_basis_amount', 10, 3)->default(100);
            $table->string('reference_basis_unit', 20)->default('g');
            $table->string('verification_status', 30)->default('verified');
            $table->boolean('is_primary')->default(false);
            $table->timestamp('verified_at')->nullable();
            $table->json('metadata')->nullable();
            $table->timestamps();

            $table->unique(
                ['ingredient_id', 'nutrition_source_id', 'source_record_id'],
                'ingredient_source_record_unique'
            );
            $table->index(['ingredient_id', 'is_primary'], 'ingredient_primary_source_index');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('ingredient_source_references');

        Schema::table('nutrition_sources', function (Blueprint $table) {
            $table->dropUnique('nutrition_sources_code_unique');
            $table->dropColumn('code');
        });
    }
};
