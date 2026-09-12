<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Reorder category IDs:
 *   - "อาหารเพื่อสุขภาพ"  (slug: healthy-food)     → ID 1
 *   - "อาหารตามสั่ง"      (slug: made-to-order)    → ID 2
 *
 * Current state (from ReferenceDataSeeder):
 *   ID  1 → อาหารตามสั่ง   (made-to-order)
 *   ID 14 → อาหารเพื่อสุขภาพ (healthy-food)
 *
 * Strategy:
 *   1. Disable FK checks.
 *   2. Move ID 1  (made-to-order)  to a temporary safe ID (99).
 *   3. Move ID 14 (healthy-food)   to ID 1.
 *   4. Move temp  (99)             to ID 2.
 *   5. Update foods.category_id to match.
 *   6. Re-enable FK checks.
 */
return new class extends Migration
{
    public function up(): void
    {
        DB::statement('SET FOREIGN_KEY_CHECKS=0');

        // Move made-to-order (1) → temp 99
        DB::table('categories')->where('id', 1)->update(['id' => 99]);
        DB::table('foods')->where('category_id', 1)->update(['category_id' => 99]);

        // Move healthy-food (14) → 1
        DB::table('categories')->where('id', 14)->update(['id' => 1]);
        DB::table('foods')->where('category_id', 14)->update(['category_id' => 1]);

        // Move made-to-order (99) → 2
        DB::table('categories')->where('id', 99)->update(['id' => 2]);
        DB::table('foods')->where('category_id', 99)->update(['category_id' => 2]);

        DB::statement('SET FOREIGN_KEY_CHECKS=1');
    }

    public function down(): void
    {
        DB::statement('SET FOREIGN_KEY_CHECKS=0');

        // Reverse: move made-to-order (2) → temp 99
        DB::table('categories')->where('id', 2)->update(['id' => 99]);
        DB::table('foods')->where('category_id', 2)->update(['category_id' => 99]);

        // Move healthy-food (1) → 14
        DB::table('categories')->where('id', 1)->update(['id' => 14]);
        DB::table('foods')->where('category_id', 1)->update(['category_id' => 14]);

        // Move made-to-order (99) → 1
        DB::table('categories')->where('id', 99)->update(['id' => 1]);
        DB::table('foods')->where('category_id', 99)->update(['category_id' => 1]);

        DB::statement('SET FOREIGN_KEY_CHECKS=1');
    }
};
