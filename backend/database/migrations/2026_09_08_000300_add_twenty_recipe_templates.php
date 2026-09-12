<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    private const SEED_NOTE = 'ชุดแม่แบบอาหารตามสั่งและข้าวราดแกง 20 รายการ';

    public function up(): void
    {
        Schema::table('recipe_templates', function (Blueprint $table) {
            $table->string('menu_group', 40)->nullable()->after('label')->index();
        });
        DB::table('recipe_templates')
            ->whereIn('key', ['kaprao', 'kua_kling', 'garlic_pepper', 'stir_fried_chili', 'fried', 'grilled'])
            ->update(['menu_group' => 'made_to_order']);

        $now = now();
        foreach (config('menu_ingredient_template_expansion', []) as $key => $profile) {
            if (DB::table('recipe_templates')->where('key', $key)->exists()) {
                continue;
            }

            $templateId = DB::table('recipe_templates')->insertGetId([
                'key' => $key,
                'label' => $profile['label'],
                'menu_group' => $profile['menu_group'],
                'name_pattern' => $profile['name_pattern'],
                'aliases' => json_encode($profile['aliases'], JSON_UNESCAPED_UNICODE),
                'semantic_tags' => json_encode($profile['semantic_tags'] ?? [], JSON_UNESCAPED_UNICODE),
                'prefer_minced_pork' => $profile['prefer_minced_pork'] ?? false,
                'version' => 1,
                'status' => 'approved',
                'is_active' => true,
                'reviewed_at' => $now,
                'review_note' => self::SEED_NOTE,
                'created_at' => $now,
                'updated_at' => $now,
            ]);

            foreach ($profile['components'] as $sortOrder => $component) {
                $ingredientId = DB::table('ingredients')->where('name', $component['ingredient'])->value('id');
                if (! $ingredientId) {
                    continue;
                }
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

    public function down(): void
    {
        DB::table('recipe_templates')->where('review_note', self::SEED_NOTE)->delete();
        Schema::table('recipe_templates', function (Blueprint $table) {
            $table->dropIndex(['menu_group']);
            $table->dropColumn('menu_group');
        });
    }
};
