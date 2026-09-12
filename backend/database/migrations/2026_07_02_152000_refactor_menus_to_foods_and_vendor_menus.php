<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // 1. Drop foreign keys on menus BEFORE renaming it to prevent MySQL index dependency errors
        Schema::table('menus', function (Blueprint $table) {
            $table->dropForeign(['vendor_id']);
            $table->dropForeign(['category_id']);
        });

        // 2. Create foods table
        Schema::create('foods', function (Blueprint $table) {
            $table->id();
            $table->foreignId('category_id')->nullable()->constrained()->nullOnDelete();
            $table->string('name');
            $table->string('slug');
            $table->text('description')->nullable();
            $table->string('default_image')->nullable();
            $table->timestamps();
        });

        // 3. Rename menus table to vendor_menus
        Schema::rename('menus', 'vendor_menus');

        // 4. Drop unique key constraint on the old menus table structure
        Schema::table('vendor_menus', function (Blueprint $table) {
            $table->dropUnique('menus_vendor_id_slug_unique');
        });

        // 5. Alter vendor_menus table (add new columns, allow food_id to be null temporarily for migration)
        Schema::table('vendor_menus', function (Blueprint $table) {
            $table->foreignId('food_id')->nullable()->after('vendor_id');
            $table->text('special_note')->nullable()->after('image');
            $table->unsignedInteger('stock')->default(100)->after('is_available');
            $table->unsignedInteger('daily_limit')->default(100)->after('stock');
        });

        // 6. Data Migration: Copy distinct menus into foods and map food_id in vendor_menus
        $oldMenus = DB::table('vendor_menus')->get();
        $foodMap = []; // Key: name|slug|category_id, Value: food_id

        foreach ($oldMenus as $oldMenu) {
            $key = $oldMenu->name.'|'.$oldMenu->slug.'|'.($oldMenu->category_id ?? 'null');

            if (! isset($foodMap[$key])) {
                // Insert distinct food
                $foodId = DB::table('foods')->insertGetId([
                    'category_id' => $oldMenu->category_id,
                    'name' => $oldMenu->name,
                    'slug' => $oldMenu->slug,
                    'description' => $oldMenu->description,
                    'default_image' => $oldMenu->image,
                    'created_at' => $oldMenu->created_at,
                    'updated_at' => $oldMenu->updated_at,
                ]);
                $foodMap[$key] = $foodId;
            }

            // Update vendor menu to reference the newly created food item
            DB::table('vendor_menus')->where('id', $oldMenu->id)->update([
                'food_id' => $foodMap[$key],
            ]);
        }

        // 7. Enforce constraints on vendor_menus and drop duplicated columns
        Schema::table('vendor_menus', function (Blueprint $table) {
            $table->foreignId('food_id')->nullable(false)->change()->constrained('foods')->cascadeOnDelete();
            $table->foreign('vendor_id')->references('id')->on('vendors')->cascadeOnDelete();

            // Drop duplicated columns
            $table->dropColumn(['category_id', 'name', 'slug', 'description']);

            // Add new unique constraint
            $table->unique(['vendor_id', 'food_id']);
        });

        // 8. Create food_images and vendor_menu_images tables
        Schema::create('food_images', function (Blueprint $table) {
            $table->id();
            $table->foreignId('food_id')->constrained('foods')->cascadeOnDelete();
            $table->string('image');
            $table->boolean('is_primary')->default(false);
            $table->unsignedInteger('sort_order')->default(0);
            $table->timestamps();
        });

        Schema::create('vendor_menu_images', function (Blueprint $table) {
            $table->id();
            $table->foreignId('vendor_menu_id')->constrained('vendor_menus')->cascadeOnDelete();
            $table->string('image');
            $table->boolean('is_primary')->default(false);
            $table->unsignedInteger('sort_order')->default(0);
            $table->timestamps();
        });

        // 9. Create food_allergens pivot and migrate data
        Schema::create('food_allergens', function (Blueprint $table) {
            $table->id();
            $table->foreignId('food_id')->constrained('foods')->cascadeOnDelete();
            $table->foreignId('allergen_id')->constrained('allergens')->cascadeOnDelete();
            $table->timestamps();
            $table->unique(['food_id', 'allergen_id']);
        });

        $oldMenuAllergens = DB::table('menu_allergens')->get();
        foreach ($oldMenuAllergens as $oldAllergen) {
            $vMenu = DB::table('vendor_menus')->where('id', $oldAllergen->menu_id)->first();
            if ($vMenu) {
                DB::table('food_allergens')->insertOrIgnore([
                    'food_id' => $vMenu->food_id,
                    'allergen_id' => $oldAllergen->allergen_id,
                    'created_at' => $oldAllergen->created_at,
                    'updated_at' => $oldAllergen->updated_at,
                ]);
            }
        }
        Schema::dropIfExists('menu_allergens');

        // 10. Create food_tastes pivot and migrate data
        Schema::create('food_tastes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('food_id')->constrained('foods')->cascadeOnDelete();
            $table->foreignId('taste_tag_id')->constrained('taste_tags')->cascadeOnDelete();
            $table->timestamps();
            $table->unique(['food_id', 'taste_tag_id']);
        });

        $oldMenuTastes = DB::table('menu_tastes')->get();
        foreach ($oldMenuTastes as $oldTaste) {
            $vMenu = DB::table('vendor_menus')->where('id', $oldTaste->menu_id)->first();
            if ($vMenu) {
                DB::table('food_tastes')->insertOrIgnore([
                    'food_id' => $vMenu->food_id,
                    'taste_tag_id' => $oldTaste->taste_tag_id,
                    'created_at' => $oldTaste->created_at,
                    'updated_at' => $oldTaste->updated_at,
                ]);
            }
        }
        Schema::dropIfExists('menu_tastes');

        // 11. Update nutritions table reference: map old menu_id to food_id and rename column
        $nutritions = DB::table('nutritions')->get();
        foreach ($nutritions as $nutrition) {
            $vMenu = DB::table('vendor_menus')->where('id', $nutrition->menu_id)->first();
            if ($vMenu) {
                DB::table('nutritions')->where('id', $nutrition->id)->update([
                    'menu_id' => $vMenu->food_id,
                ]);
            }
        }

        Schema::table('nutritions', function (Blueprint $table) {
            $table->dropForeign(['menu_id']);
            $table->renameColumn('menu_id', 'food_id');
        });
        Schema::table('nutritions', function (Blueprint $table) {
            $table->foreign('food_id')->references('id')->on('foods')->cascadeOnDelete();
        });

        // 12. Rename foreign keys in existing tables from menu_id to vendor_menu_id
        // favorites
        Schema::table('favorites', function (Blueprint $table) {
            $table->dropForeign(['menu_id']);
            $table->renameColumn('menu_id', 'vendor_menu_id');
        });
        Schema::table('favorites', function (Blueprint $table) {
            $table->foreign('vendor_menu_id')->references('id')->on('vendor_menus')->cascadeOnDelete();
        });

        // reviews
        Schema::table('reviews', function (Blueprint $table) {
            $table->dropForeign(['menu_id']);
            $table->renameColumn('menu_id', 'vendor_menu_id');
        });
        Schema::table('reviews', function (Blueprint $table) {
            $table->foreign('vendor_menu_id')->references('id')->on('vendor_menus')->nullOnDelete();
        });

        // order_items
        Schema::table('order_items', function (Blueprint $table) {
            $table->dropForeign(['menu_id']);
            $table->renameColumn('menu_id', 'vendor_menu_id');
        });
        Schema::table('order_items', function (Blueprint $table) {
            $table->foreign('vendor_menu_id')->references('id')->on('vendor_menus')->restrictOnDelete();
        });

        // recommendations
        Schema::table('recommendations', function (Blueprint $table) {
            $table->dropForeign(['menu_id']);
            $table->renameColumn('menu_id', 'vendor_menu_id');
        });
        Schema::table('recommendations', function (Blueprint $table) {
            $table->foreign('vendor_menu_id')->references('id')->on('vendor_menus')->cascadeOnDelete();
        });
    }

    public function down(): void
    {
        // 1. Revert foreign keys in existing tables from vendor_menu_id back to menu_id
        // recommendations
        Schema::table('recommendations', function (Blueprint $table) {
            $table->dropForeign(['vendor_menu_id']);
            $table->renameColumn('vendor_menu_id', 'menu_id');
        });

        // order_items
        Schema::table('order_items', function (Blueprint $table) {
            $table->dropForeign(['vendor_menu_id']);
            $table->renameColumn('vendor_menu_id', 'menu_id');
        });

        // reviews
        Schema::table('reviews', function (Blueprint $table) {
            $table->dropForeign(['vendor_menu_id']);
            $table->renameColumn('vendor_menu_id', 'menu_id');
        });

        // favorites
        Schema::table('favorites', function (Blueprint $table) {
            $table->dropForeign(['vendor_menu_id']);
            $table->renameColumn('vendor_menu_id', 'menu_id');
        });

        // 2. Revert nutritions table
        Schema::table('nutritions', function (Blueprint $table) {
            $table->dropForeign(['food_id']);
            $table->renameColumn('food_id', 'menu_id');
        });

        // 3. Recreate old pivot tables menu_tastes and menu_allergens
        Schema::create('menu_tastes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('menu_id')->nullable();
            $table->foreignId('taste_tag_id')->nullable();
            $table->timestamps();
        });

        Schema::create('menu_allergens', function (Blueprint $table) {
            $table->id();
            $table->foreignId('menu_id')->nullable();
            $table->foreignId('allergen_id')->nullable();
            $table->timestamps();
        });

        // Migrate back allergen and taste data
        $foodAllergens = DB::table('food_allergens')->get();
        foreach ($foodAllergens as $fa) {
            $vMenu = DB::table('vendor_menus')->where('food_id', $fa->food_id)->first();
            if ($vMenu) {
                DB::table('menu_allergens')->insertOrIgnore([
                    'menu_id' => $vMenu->id,
                    'allergen_id' => $fa->allergen_id,
                    'created_at' => $fa->created_at,
                    'updated_at' => $fa->updated_at,
                ]);
            }
        }

        $foodTastes = DB::table('food_tastes')->get();
        foreach ($foodTastes as $ft) {
            $vMenu = DB::table('vendor_menus')->where('food_id', $ft->food_id)->first();
            if ($vMenu) {
                DB::table('menu_tastes')->insertOrIgnore([
                    'menu_id' => $vMenu->id,
                    'taste_tag_id' => $ft->taste_tag_id,
                    'created_at' => $ft->created_at,
                    'updated_at' => $ft->updated_at,
                ]);
            }
        }

        Schema::dropIfExists('food_tastes');
        Schema::dropIfExists('food_allergens');
        Schema::dropIfExists('vendor_menu_images');
        Schema::dropIfExists('food_images');

        // 4. Restore original columns to vendor_menus and rename back to menus
        Schema::table('vendor_menus', function (Blueprint $table) {
            $table->dropUnique(['vendor_id', 'food_id']);
            $table->dropForeign(['food_id']);
            $table->dropForeign(['vendor_id']);

            $table->foreignId('category_id')->nullable();
            $table->string('name')->default('');
            $table->string('slug')->default('');
            $table->text('description')->nullable();
        });

        // Copy back info from foods to menus
        $vMenus = DB::table('vendor_menus')->get();
        foreach ($vMenus as $vm) {
            $food = DB::table('foods')->where('id', $vm->food_id)->first();
            if ($food) {
                DB::table('vendor_menus')->where('id', $vm->id)->update([
                    'category_id' => $food->category_id,
                    'name' => $food->name,
                    'slug' => $food->slug,
                    'description' => $food->description,
                ]);
            }
        }

        Schema::table('vendor_menus', function (Blueprint $table) {
            $table->dropColumn(['food_id', 'special_note', 'stock', 'daily_limit']);
        });

        Schema::rename('vendor_menus', 'menus');

        // Reconnect constraints on recommendations, order_items, reviews, favorites, nutritions
        Schema::table('recommendations', function (Blueprint $table) {
            $table->foreign('menu_id')->references('id')->on('menus')->cascadeOnDelete();
        });
        Schema::table('order_items', function (Blueprint $table) {
            $table->foreign('menu_id')->references('id')->on('menus')->restrictOnDelete();
        });
        Schema::table('reviews', function (Blueprint $table) {
            $table->foreign('menu_id')->references('id')->on('menus')->nullOnDelete();
        });
        Schema::table('favorites', function (Blueprint $table) {
            $table->foreign('menu_id')->references('id')->on('menus')->cascadeOnDelete();
        });
        Schema::table('nutritions', function (Blueprint $table) {
            $table->foreign('menu_id')->references('id')->on('menus')->cascadeOnDelete();
        });
        Schema::table('menus', function (Blueprint $table) {
            $table->foreign('vendor_id')->references('id')->on('vendors')->cascadeOnDelete();
            $table->foreign('category_id')->references('id')->on('categories')->nullOnDelete();
            $table->unique(['vendor_id', 'slug']);
        });

        Schema::dropIfExists('foods');
    }
};
