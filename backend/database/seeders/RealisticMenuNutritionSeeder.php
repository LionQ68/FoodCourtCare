<?php

namespace Database\Seeders;

use App\Models\Allergen;
use App\Models\Category;
use App\Models\Food;
use App\Models\Ingredient;
use App\Models\IngredientAlias;
use App\Models\IngredientCategory;
use App\Models\Recipe;
use App\Services\RecipeService;
use Illuminate\Database\Seeder;
use RuntimeException;

class RealisticMenuNutritionSeeder extends Seeder
{
    /**
     * Correct demo recipe data without writing nutrition totals by hand.
     * RecipeService remains the single authoritative calculation path.
     */
    public function run(RecipeService $recipeService): void
    {
        $recipesToRecalculate = $this->correctCookedRiceReferences();
        $this->ensureSpecialisedIngredients();

        $alreadyCalculated = collect([
            $this->replaceRecipe($recipeService, ['ลูกชิ้นทอด (ไม้ละ)'], [
                ['name' => 'Pork Balls', 'quantity' => 50.0, 'unit' => 'g'],
                // Absorbed oil, not the full fryer volume.
                ['name' => 'Cooking Oil', 'quantity' => 3.0, 'unit' => 'ml'],
                ['name' => 'Sweet Chili Sauce', 'quantity' => 10.0, 'unit' => 'g'],
                ['name' => 'Cucumber', 'quantity' => 20.0, 'unit' => 'g'],
            ]),
            $this->replaceRecipe($recipeService, ['ไก่ทอดสไตล์หาดใหญ่ (ชิ้น)'], [
                ['name' => 'Chicken Wings', 'quantity' => 120.0, 'unit' => 'g'],
                ['name' => 'Garlic', 'quantity' => 8.0, 'unit' => 'g'],
                ['name' => 'Pepper', 'quantity' => 2.0, 'unit' => 'g'],
                ['name' => 'Fish Sauce', 'quantity' => 6.0, 'unit' => 'ml'],
                ['name' => 'Soy Sauce', 'quantity' => 4.0, 'unit' => 'ml'],
                ['name' => 'Tempura Flour', 'quantity' => 10.0, 'unit' => 'g'],
                // Estimated oil retained by one fried portion.
                ['name' => 'Cooking Oil', 'quantity' => 6.0, 'unit' => 'ml'],
                ['name' => 'Shallots', 'quantity' => 10.0, 'unit' => 'g'],
            ]),
            $this->replaceRecipe($recipeService, ['เฟรนช์ฟรายส์ชีส'], [
                // French Fries nutrition already includes frying fat.
                ['name' => 'French Fries', 'quantity' => 100.0, 'unit' => 'g'],
                ['name' => 'Cheese Sauce', 'quantity' => 25.0, 'unit' => 'g'],
                ['name' => 'Mayonnaise', 'quantity' => 5.0, 'unit' => 'g'],
                ['name' => 'Tomato Ketchup', 'quantity' => 10.0, 'unit' => 'g'],
                ['name' => 'Salt', 'quantity' => 0.5, 'unit' => 'g'],
            ]),
            $this->replaceRecipe($recipeService, ['เซ็ตข้าวเหนียว น้ำพริกหนุ่ม ไส้อั่ว'], [
                ['name' => 'Steamed Glutinous Rice', 'quantity' => 100.0, 'unit' => 'g'],
                ['name' => 'Sai Ua Sausage', 'quantity' => 70.0, 'unit' => 'g'],
                ['name' => 'Chili', 'quantity' => 20.0, 'unit' => 'g'],
                ['name' => 'Garlic', 'quantity' => 10.0, 'unit' => 'g'],
                ['name' => 'Shallots', 'quantity' => 10.0, 'unit' => 'g'],
                ['name' => 'Fish Sauce', 'quantity' => 5.0, 'unit' => 'ml'],
                ['name' => 'Cucumber', 'quantity' => 30.0, 'unit' => 'g'],
            ]),
            $this->replaceRecipe($recipeService, ['แกงฮังเล (กับข้าว)'], [
                ['name' => 'Pork Belly', 'quantity' => 50.0, 'unit' => 'g'],
                ['name' => 'Pork Ribs', 'quantity' => 60.0, 'unit' => 'g'],
                ['name' => 'Hung Lay Curry Paste', 'quantity' => 25.0, 'unit' => 'g'],
                ['name' => 'Tamarind Paste', 'quantity' => 10.0, 'unit' => 'g'],
                ['name' => 'Palm Sugar', 'quantity' => 8.0, 'unit' => 'g'],
                ['name' => 'Pickled Garlic', 'quantity' => 10.0, 'unit' => 'g'],
                ['name' => 'Ginger', 'quantity' => 10.0, 'unit' => 'g'],
                ['name' => 'Peanuts', 'quantity' => 10.0, 'unit' => 'g'],
                ['name' => 'Soy Sauce', 'quantity' => 5.0, 'unit' => 'ml'],
            ]),
            $this->replaceKhaoSoiRecipe($recipeService, 'ข้าวซอยไก่', 'Chicken Thigh'),
            $this->replaceKhaoSoiRecipe($recipeService, 'ข้าวซอยเนื้อ', 'Beef'),
            $this->replaceCoffeeRecipe($recipeService),
        ])->filter()->map(fn ($id) => (int) $id);

        $alreadyCalculated = $alreadyCalculated
            ->merge($this->convertCurryOnRiceRecipesToBatch($recipeService))
            ->unique()
            ->values();

        $missingConversions = Recipe::query()
            ->where('is_active', true)
            ->whereHas('ingredients', fn ($query) => $query
                ->where('quantity', '>', 0)
                ->where(function ($missing) {
                    $missing->whereNull('converted_quantity_g')
                        ->orWhere('converted_quantity_g', '<=', 0);
                }))
            ->pluck('id');

        collect($recipesToRecalculate)
            ->merge($missingConversions)
            ->unique()
            ->reject(fn ($id) => $alreadyCalculated->contains((int) $id))
            ->each(fn ($id) => $this->recalculateStoredRecipe($recipeService, (int) $id));
    }

    private function correctCookedRiceReferences(): array
    {
        $recipeIds = [];
        $values = [
            'calories_100g' => 130.0,
            'protein_100g' => 2.7,
            'carbs_100g' => 28.2,
            'fat_100g' => 0.3,
            'sugar_100g' => 0.1,
            'sodium_100g' => 1.0,
            'nutrition_source' => 'USDA',
        ];

        foreach (['Rice', 'Jasmine Rice'] as $name) {
            $ingredient = Ingredient::query()
                ->whereNull('vendor_id')
                ->where('name', $name)
                ->first();
            if (! $ingredient) {
                continue;
            }

            $ingredient->fill($values);
            if (! $ingredient->isDirty()) {
                continue;
            }

            $recipeIds = array_merge($recipeIds, $ingredient->recipeItems()
                ->whereHas('recipe', fn ($query) => $query->where('is_active', true))
                ->pluck('recipe_id')
                ->all());
            $ingredient->save();
        }

        return array_values(array_unique($recipeIds));
    }

    private function ensureSpecialisedIngredients(): void
    {
        $definitions = [
            [
                'name' => 'Steamed Glutinous Rice',
                'name_th' => 'ข้าวเหนียวนึ่ง',
                'category' => 'Rice',
                'base_unit' => 'g',
                'display_unit' => 'cup',
                'weight_per_unit' => 100.0,
                'calories_100g' => 231.0,
                'protein_100g' => 4.9,
                'carbs_100g' => 51.7,
                'fat_100g' => 0.4,
                'sugar_100g' => 0.1,
                'sodium_100g' => 2.0,
                'nutrition_source' => 'ThaiFDA',
                'notes' => 'ข้าวเหนียวนึ่งสุก ไม่เติมกะทิ น้ำตาล หรือเกลือ',
                'aliases' => ['ข้าวเหนียวนึ่ง', 'Steamed Sticky Rice'],
            ],
            [
                'name' => 'Sai Ua Sausage',
                'name_th' => 'ไส้อั่ว',
                'category' => 'Meat',
                'base_unit' => 'g',
                'display_unit' => 'piece',
                'weight_per_unit' => 70.0,
                'calories_100g' => 340.0,
                'protein_100g' => 14.0,
                'carbs_100g' => 7.0,
                'fat_100g' => 28.0,
                'sugar_100g' => 2.0,
                'sodium_100g' => 900.0,
                'nutrition_source' => 'ThaiFDA',
                'notes' => 'ไส้อั่วหมูสมุนไพรสุก',
                'aliases' => ['ไส้อั่ว', 'Northern Thai Sausage'],
            ],
            [
                'name' => 'Cheese Sauce',
                'name_th' => 'ซอสชีส',
                'category' => 'Dairy',
                'base_unit' => 'g',
                'display_unit' => 'tablespoon',
                'weight_per_unit' => 15.0,
                'calories_100g' => 180.0,
                'protein_100g' => 6.0,
                'carbs_100g' => 9.0,
                'fat_100g' => 13.0,
                'sugar_100g' => 4.0,
                'sodium_100g' => 850.0,
                'nutrition_source' => 'USDA',
                'notes' => 'ซอสชีสพร้อมรับประทาน ค่าเฉลี่ยต่อ 100 กรัม',
                'aliases' => ['ซอสชีส', 'Nacho Cheese Sauce'],
            ],
            [
                'name' => 'Brewed Espresso',
                'name_th' => 'เอสเพรสโซสกัด',
                'category' => 'Beverage',
                'base_unit' => 'ml',
                'display_unit' => 'shot',
                'weight_per_unit' => 30.0,
                'density_g_per_ml' => 1.0,
                'calories_100g' => 9.0,
                'protein_100g' => 0.1,
                'carbs_100g' => 1.7,
                'fat_100g' => 0.2,
                'sugar_100g' => 0.0,
                'sodium_100g' => 14.0,
                'nutrition_source' => 'USDA',
                'notes' => 'กาแฟเอสเพรสโซที่สกัดแล้ว ไม่ใช่น้ำหนักผงกาแฟแห้ง',
                'aliases' => ['เอสเพรสโซ', 'Espresso Shot'],
            ],
        ];

        foreach ($definitions as $definition) {
            $categoryId = IngredientCategory::query()
                ->where('name', $definition['category'])
                ->value('id');
            if (! $categoryId) {
                throw new RuntimeException("Ingredient category {$definition['category']} is missing.");
            }

            $aliases = $definition['aliases'];
            unset($definition['category'], $definition['aliases']);
            $ingredient = Ingredient::query()->updateOrCreate(
                ['vendor_id' => null, 'name' => $definition['name']],
                [
                    ...$definition,
                    'category_id' => $categoryId,
                    'cost_per_unit' => 0,
                    'supplier' => null,
                    'barcode' => null,
                    'is_active' => true,
                ]
            );

            foreach ($aliases as $alias) {
                IngredientAlias::query()->firstOrCreate([
                    'ingredient_id' => $ingredient->id,
                    'alias' => $alias,
                ]);
            }
        }
    }

    private function replaceCoffeeRecipe(RecipeService $recipeService): ?int
    {
        $food = Food::query()
            ->whereIn('name', ['กาแฟสด (อเมริกาโน่ / ลาเต้)', 'กาแฟลาเต้เย็น'])
            ->first();
        if (! $food) {
            return null;
        }

        $food->update([
            'name' => 'กาแฟลาเต้เย็น',
            'description' => 'เอสเพรสโซสกัดสดผสมนมสดและน้ำเชื่อมเล็กน้อย เสิร์ฟเย็น',
        ]);

        $milkAllergen = Allergen::query()->where('slug', 'milk')->value('id');
        if ($milkAllergen) {
            $food->allergens()->syncWithoutDetaching([$milkAllergen]);
        }

        return $this->replaceRecipeForFood($recipeService, $food, [
            ['name' => 'Brewed Espresso', 'quantity' => 60.0, 'unit' => 'ml'],
            ['name' => 'Milk', 'quantity' => 150.0, 'unit' => 'ml'],
            ['name' => 'Simple Syrup', 'quantity' => 10.0, 'unit' => 'ml'],
            ['name' => 'Crushed Ice', 'quantity' => 150.0, 'unit' => 'g'],
        ]);
    }

    private function replaceKhaoSoiRecipe(
        RecipeService $recipeService,
        string $foodName,
        string $protein
    ): ?int {
        return $this->replaceRecipe($recipeService, [$foodName], [
            ['name' => 'Khao Soi Noodles', 'quantity' => 100.0, 'unit' => 'g'],
            ['name' => $protein, 'quantity' => 80.0, 'unit' => 'g'],
            ['name' => 'Coconut Milk', 'quantity' => 60.0, 'unit' => 'ml'],
            ['name' => 'Red Curry Paste', 'quantity' => 15.0, 'unit' => 'g'],
            ['name' => 'Palm Sugar', 'quantity' => 5.0, 'unit' => 'g'],
            ['name' => 'Pickled Mustard Greens', 'quantity' => 20.0, 'unit' => 'g'],
            ['name' => 'Shallots', 'quantity' => 10.0, 'unit' => 'g'],
            ['name' => 'Lime Juice', 'quantity' => 15.0, 'unit' => 'ml'],
            ['name' => 'Fish Sauce', 'quantity' => 5.0, 'unit' => 'ml'],
        ]);
    }

    private function replaceRecipe(
        RecipeService $recipeService,
        array $foodNames,
        array $ingredients
    ): ?int {
        $food = Food::query()->whereIn('name', $foodNames)->first();

        return $food ? $this->replaceRecipeForFood($recipeService, $food, $ingredients) : null;
    }

    /**
     * Curry-on-rice dishes are cooked as one pot and portioned for sale.
     * Expand the existing per-serving formula to 20 servings so the
     * authoritative nutrition result per serving remains unchanged.
     *
     * @return array<int, int>
     */
    private function convertCurryOnRiceRecipesToBatch(RecipeService $recipeService): array
    {
        $categoryId = Category::query()->where('slug', 'curry-on-rice')->value('id');
        if (! $categoryId) {
            return [];
        }

        $targetYield = 20;
        $recipeIds = [];
        $foods = Food::query()
            ->where('category_id', $categoryId)
            ->with('activeRecipe.ingredients')
            ->get();

        foreach ($foods as $food) {
            $recipe = $food->activeRecipe;
            if (! $recipe || $recipe->ingredients->isEmpty()) {
                continue;
            }

            $currentYield = max(1, (int) $recipe->yield_servings);
            $currentConvertedWeight = $recipe->ingredients
                ->sum(fn ($item) => (float) $item->converted_quantity_g);
            $storedCookedWeight = (float) $recipe->cooked_batch_weight_g;
            $scale = $targetYield / $currentYield;

            // A specialised correction may have restored per-serving rows on
            // an already-migrated batch recipe. Detect that state from the
            // persisted batch weight and expand the rows back to the pot.
            if ($recipe->recipe_type === 'batch' && $currentYield === $targetYield) {
                $scale = $storedCookedWeight > 0 && $currentConvertedWeight > 0
                    ? $storedCookedWeight / $currentConvertedWeight
                    : 1.0;
                if (abs($scale - 1.0) < 0.00005) {
                    $scale = 1.0;
                }
            }
            $rows = $recipe->ingredients->map(fn ($item) => [
                'ingredient_id' => $item->ingredient_id,
                'quantity' => round((float) $item->quantity * $scale, 4),
                'unit' => $item->unit,
                'loss_percent' => (float) $item->loss_percent,
                'optional' => (bool) $item->optional,
                'sort_order' => $item->sort_order,
            ])->all();
            $cookedBatchWeight = round($currentConvertedWeight * $scale, 4);

            $alreadyConverted = $recipe->recipe_type === 'batch'
                && $currentYield === $targetYield
                && $storedCookedWeight > 0
                && $scale === 1.0;
            if (! $alreadyConverted) {
                $recipe = $recipeService->update($recipe->id, [
                    'recipe_type' => 'batch',
                    'yield_servings' => $targetYield,
                    'cooked_batch_weight_g' => $cookedBatchWeight,
                    'ingredients' => $rows,
                ]);
            }

            $recipeIds[] = $recipe->id;
        }

        return $recipeIds;
    }

    private function replaceRecipeForFood(
        RecipeService $recipeService,
        Food $food,
        array $ingredients
    ): int {
        $rows = collect($ingredients)->values()->map(function ($row, $index) {
            $ingredientId = Ingredient::query()
                ->whereNull('vendor_id')
                ->where('name', $row['name'])
                ->value('id');
            if (! $ingredientId) {
                throw new RuntimeException("Ingredient {$row['name']} is missing.");
            }

            return [
                'ingredient_id' => $ingredientId,
                'quantity' => $row['quantity'],
                'unit' => $row['unit'],
                'loss_percent' => 0,
                'optional' => false,
                'sort_order' => $index,
            ];
        })->all();

        $recipe = $food->activeRecipe;
        if ($recipe) {
            $recipe->loadMissing('ingredients');
            $storedRows = $recipe->ingredients->values();
            $matches = $storedRows->count() === count($rows)
                && $storedRows->every(function ($stored, $index) use ($rows) {
                    $expected = $rows[$index];

                    return $stored->ingredient_id === $expected['ingredient_id']
                        && abs((float) $stored->quantity - (float) $expected['quantity']) < 0.00005
                        && $stored->unit === $expected['unit']
                        && abs((float) $stored->loss_percent - (float) $expected['loss_percent']) < 0.00005
                        && (bool) $stored->optional === (bool) $expected['optional']
                        && (int) $stored->sort_order === (int) $expected['sort_order']
                        && (float) $stored->converted_quantity_g > 0;
                });
            if ($matches) {
                return $recipe->id;
            }

            $updated = $recipeService->update($recipe->id, ['ingredients' => $rows]);

            return $updated->id;
        }

        $created = $recipeService->create([
            'food_id' => $food->id,
            'name' => "สูตรต้นตำรับ {$food->name}",
            'description' => $food->description,
            'recipe_type' => 'per_serving',
            'yield_servings' => 1,
            'version' => 1,
            'is_active' => true,
            'ingredients' => $rows,
        ]);

        return $created->id;
    }

    private function recalculateStoredRecipe(RecipeService $recipeService, int $recipeId): void
    {
        $recipe = Recipe::query()->with('ingredients')->find($recipeId);
        if (! $recipe) {
            return;
        }

        $rows = $recipe->ingredients->map(fn ($item) => [
            'ingredient_id' => $item->ingredient_id,
            'quantity' => (float) $item->quantity,
            'unit' => $item->unit,
            'loss_percent' => (float) $item->loss_percent,
            'optional' => (bool) $item->optional,
            'sort_order' => $item->sort_order,
        ])->all();

        $recipeService->update($recipe->id, ['ingredients' => $rows]);
    }
}
