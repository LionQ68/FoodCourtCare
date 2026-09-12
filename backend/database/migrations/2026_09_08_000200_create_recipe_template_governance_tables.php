<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('recipe_templates', function (Blueprint $table) {
            $table->id();
            $table->string('key', 100);
            $table->string('label', 150);
            $table->string('name_pattern');
            $table->json('aliases');
            $table->json('semantic_tags')->nullable();
            $table->boolean('prefer_minced_pork')->default(false);
            $table->unsignedInteger('version')->default(1);
            $table->string('status', 30)->default('draft');
            $table->boolean('is_active')->default(false);
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('reviewed_at')->nullable();
            $table->text('review_note')->nullable();
            $table->timestamps();
            $table->unique(['key', 'version']);
            $table->index(['key', 'status', 'is_active']);
        });

        Schema::create('recipe_template_ingredients', function (Blueprint $table) {
            $table->id();
            $table->foreignId('recipe_template_id')->constrained('recipe_templates')->cascadeOnDelete();
            $table->foreignId('ingredient_id')->constrained('ingredients')->restrictOnDelete();
            $table->decimal('quantity', 10, 4);
            $table->string('unit', 50);
            $table->unsignedInteger('sort_order')->default(0);
            $table->timestamps();
            $table->unique(['recipe_template_id', 'ingredient_id'], 'recipe_template_ingredient_unique');
        });

        Schema::create('menu_name_aliases', function (Blueprint $table) {
            $table->id();
            $table->string('canonical_term', 150);
            $table->string('alias', 150);
            $table->string('term_type', 30)->default('spelling');
            $table->unsignedInteger('version')->default(1);
            $table->string('status', 30)->default('draft');
            $table->boolean('is_active')->default(false);
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('reviewed_at')->nullable();
            $table->text('review_note')->nullable();
            $table->timestamps();
            $table->unique(['alias', 'version']);
            $table->index(['alias', 'status', 'is_active']);
        });

        Schema::create('recipe_suggestion_events', function (Blueprint $table) {
            $table->id();
            $table->uuid('session_id');
            $table->foreignId('vendor_id')->constrained('vendors')->cascadeOnDelete();
            $table->string('menu_name');
            $table->string('normalized_menu_name', 191);
            $table->string('event_type', 40);
            $table->string('decision', 40)->nullable();
            $table->string('candidate_key', 191)->nullable();
            $table->json('semantic_signals')->nullable();
            $table->json('metadata')->nullable();
            $table->timestamps();
            $table->index(['vendor_id', 'session_id']);
            $table->index(['event_type', 'created_at']);
            $table->index(['normalized_menu_name', 'created_at']);
        });

        $now = now();
        foreach (config('menu_ingredient_suggestions.profiles', []) as $key => $profile) {
            $templateId = DB::table('recipe_templates')->insertGetId([
                'key' => $key,
                'label' => $profile['label'],
                'name_pattern' => $profile['name_pattern'],
                'aliases' => json_encode($profile['aliases'], JSON_UNESCAPED_UNICODE),
                'semantic_tags' => json_encode($profile['semantic_tags'] ?? [], JSON_UNESCAPED_UNICODE),
                'prefer_minced_pork' => $profile['prefer_minced_pork'] ?? false,
                'version' => 1,
                'status' => 'approved',
                'is_active' => true,
                'reviewed_at' => $now,
                'review_note' => 'แม่แบบเริ่มต้นที่มากับระบบ',
                'created_at' => $now,
                'updated_at' => $now,
            ]);

            foreach ($profile['components'] as $sortOrder => $component) {
                $ingredientId = DB::table('ingredients')->where('name', $component['ingredient'])->value('id');
                if ($ingredientId) {
                    DB::table('recipe_template_ingredients')->insert([
                        'recipe_template_id' => $templateId,
                        'ingredient_id' => $ingredientId,
                        'quantity' => $component['quantity'],
                        'unit' => $component['unit'],
                        'sort_order' => $sortOrder,
                        'created_at' => $now,
                        'updated_at' => $now,
                    ]);
                }
            }
        }

        foreach (config('menu_ingredient_suggestions.replacements', []) as $alias => $canonical) {
            DB::table('menu_name_aliases')->insert([
                'canonical_term' => $canonical,
                'alias' => $alias,
                'term_type' => 'spelling',
                'version' => 1,
                'status' => 'approved',
                'is_active' => true,
                'reviewed_at' => $now,
                'review_note' => 'ชื่อพ้องเริ่มต้นที่มากับระบบ',
                'created_at' => $now,
                'updated_at' => $now,
            ]);
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('recipe_suggestion_events');
        Schema::dropIfExists('menu_name_aliases');
        Schema::dropIfExists('recipe_template_ingredients');
        Schema::dropIfExists('recipe_templates');
    }
};
