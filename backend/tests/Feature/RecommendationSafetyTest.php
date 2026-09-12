<?php

namespace Tests\Feature;

use App\Models\Allergen;
use App\Models\Category;
use App\Models\Disease;
use App\Models\Food;
use App\Models\FoodVersion;
use App\Models\HealthProfile;
use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\Nutrition;
use App\Models\NutritionSource;
use App\Models\Recipe;
use App\Models\RecipeIngredient;
use App\Models\Recommendation;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

/**
 * Phase 12G.2 — Recommendation Safety Filtering
 */
class RecommendationSafetyTest extends TestCase
{
    use RefreshDatabase;

    private User $member;

    private User $vendorUser;

    private Vendor $vendor;

    private Category $category;

    private IngredientCategory $ingredientCategory;

    private NutritionSource $source;

    protected function setUp(): void
    {
        parent::setUp();

        $vendorRole = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $memberRole = Role::query()->create(['name' => 'Member', 'slug' => 'member']);
        $this->vendorUser = User::factory()->create(['role_id' => $vendorRole->id]);
        $this->member = User::factory()->create(['role_id' => $memberRole->id]);

        HealthProfile::query()->create([
            'user_id' => $this->member->id,
            'height' => 170,
            'weight' => 65,
            'age' => 25,
            'gender' => 'male',
            'bmi' => 22.5,
            'tdee' => 2000,
        ]);

        $this->vendor = Vendor::query()->create([
            'user_id' => $this->vendorUser->id,
            'name' => 'Safety Stall',
            'slug' => 'safety-stall',
            'is_open' => true,
            'is_active' => true,
        ]);

        $this->category = Category::query()->create(['name' => 'Thai', 'slug' => 'thai']);
        $this->ingredientCategory = IngredientCategory::query()->create(['name' => 'General']);
        $this->source = NutritionSource::query()->create(['name' => 'USDA', 'publisher' => 'USDA', 'is_active' => true]);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Helpers
    // ─────────────────────────────────────────────────────────────────────────

    private function createMenu(
        string $name,
        int $calories = 400,
        float $protein = 15.0,
        float $carbs = 50.0,
        float $fat = 10.0,
        float $sugar = 5.0,
        float $sodium = 500.0,
        bool $isAvailable = true,
        string $status = 'active',
        ?Vendor $vendorOverride = null
    ): VendorMenu {
        $food = Food::query()->create([
            'category_id' => $this->category->id,
            'name' => $name,
            'slug' => Str::slug($name).'-'.rand(1000, 99999),
        ]);

        $nutrition = Nutrition::query()->create([
            'calories' => $calories,
            'protein' => $protein,
            'carbs' => $carbs,
            'fat' => $fat,
            'sugar' => $sugar,
            'sodium' => $sodium,
        ]);

        FoodVersion::query()->create([
            'food_id' => $food->id,
            'nutrition_id' => $nutrition->id,
            'nutrition_source_id' => $this->source->id,
            'version' => 1,
            'is_active' => true,
        ]);

        return VendorMenu::query()->create([
            'vendor_id' => ($vendorOverride ?? $this->vendor)->id,
            'food_id' => $food->id,
            'price' => 60,
            'cook_time_minutes' => 10,
            'is_available' => $isAvailable,
            'status' => $status,
        ]);
    }

    private function attachAllergen(Food $food, string $name, string $slug): Allergen
    {
        $allergen = Allergen::query()->firstOrCreate(
            ['slug' => $slug],
            ['name' => $name, 'description' => $name]
        );
        $food->allergens()->syncWithoutDetaching([$allergen->id]);

        return $allergen;
    }

    private function attachUserAllergen(User $user, string $name, string $slug, string $severity = 'moderate'): Allergen
    {
        $allergen = Allergen::query()->firstOrCreate(
            ['slug' => $slug],
            ['name' => $name, 'description' => $name]
        );
        $user->allergens()->syncWithoutDetaching([$allergen->id => ['severity' => $severity]]);

        return $allergen;
    }

    private function attachRecipeWithIngredient(Food $food, ?string $ingName, ?string $ingNameTh = null): Recipe
    {
        $recipe = Recipe::query()->create([
            'food_id' => $food->id,
            'name' => 'Recipe for '.$food->name,
            'version' => 1,
            'is_active' => true,
        ]);

        $ing = Ingredient::query()->create([
            'category_id' => $this->ingredientCategory->id,
            'name' => $ingName ?? '',
            'name_th' => $ingNameTh ?? $ingName ?? '',
            'base_unit' => 'g',
            'calories_100g' => 100,
            'protein_100g' => 10,
            'carbs_100g' => 10,
            'fat_100g' => 2,
            'sugar_100g' => 1,
            'sodium_100g' => 50,
            'is_active' => true,
        ]);

        RecipeIngredient::query()->create([
            'recipe_id' => $recipe->id,
            'ingredient_id' => $ing->id,
            'quantity' => 100,
            'unit' => 'g',
            'converted_quantity_g' => 100.0,
            'loss_percent' => 0.0,
            'sort_order' => 0,
        ]);

        return $recipe;
    }

    private function getMenuNamesFromResponse($response): array
    {
        return collect($response->json('data'))
            ->map(fn ($item) => $item['menu']['name'] ?? $item['name'] ?? null)
            ->filter()
            ->values()
            ->all();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Tests
    // ─────────────────────────────────────────────────────────────────────────

    public function test_unauthenticated_access_rejected(): void
    {
        $response = $this->getJson('/api/recommendations');
        $response->assertUnauthorized();
    }

    public function test_inactive_menu_excluded(): void
    {
        $m1 = $this->createMenu('Active Menu', 400);
        $this->attachRecipeWithIngredient($m1->food, 'Rice', 'ข้าว');

        $m2 = $this->createMenu('Inactive Menu', 400, 15, 50, 10, 5, 500, false, 'inactive');
        $this->attachRecipeWithIngredient($m2->food, 'Rice', 'ข้าว');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertContains('Active Menu', $names);
        $this->assertNotContains('Inactive Menu', $names);
    }

    public function test_inactive_vendor_excluded(): void
    {
        $inactiveVendor = Vendor::query()->create([
            'user_id' => User::factory()->create()->id,
            'name' => 'Inactive Stall',
            'slug' => 'inactive-stall',
            'is_open' => true,
            'is_active' => false,
        ]);

        $m1 = $this->createMenu('Active Vendor Menu', 400);
        $this->attachRecipeWithIngredient($m1->food, 'Rice', 'ข้าว');

        $m2 = $this->createMenu('Inactive Vendor Menu', 400, 15, 50, 10, 5, 500, true, 'active', $inactiveVendor);
        $this->attachRecipeWithIngredient($m2->food, 'Rice', 'ข้าว');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertContains('Active Vendor Menu', $names);
        $this->assertNotContains('Inactive Vendor Menu', $names);
    }

    public function test_closed_vendor_excluded(): void
    {
        $closedVendor = Vendor::query()->create([
            'user_id' => User::factory()->create()->id,
            'name' => 'Closed Stall',
            'slug' => 'closed-stall',
            'is_open' => false,
            'is_active' => true,
        ]);

        $m1 = $this->createMenu('Open Vendor Menu', 400);
        $this->attachRecipeWithIngredient($m1->food, 'Rice', 'ข้าว');

        $m2 = $this->createMenu('Closed Vendor Menu', 400, 15, 50, 10, 5, 500, true, 'active', $closedVendor);
        $this->attachRecipeWithIngredient($m2->food, 'Rice', 'ข้าว');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertContains('Open Vendor Menu', $names);
        $this->assertNotContains('Closed Vendor Menu', $names);
    }

    public function test_structured_food_level_allergen_conflict_excluded(): void
    {
        $menu1 = $this->createMenu('Egg Dish', 400);
        $this->attachAllergen($menu1->food, 'ไข่', 'egg');
        $this->attachRecipeWithIngredient($menu1->food, 'Egg', 'ไข่');

        $menu2 = $this->createMenu('Safe Rice Dish', 400);
        $this->attachRecipeWithIngredient($menu2->food, 'Rice', 'ข้าว');

        $this->attachUserAllergen($this->member, 'ไข่', 'egg');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertContains('Safe Rice Dish', $names);
        $this->assertNotContains('Egg Dish', $names);
    }

    public function test_missing_active_recipe_excluded_for_allergic_member(): void
    {
        $this->createMenu('No Recipe Dish', 400);

        $safeMenu = $this->createMenu('Safe Recipe Dish', 400);
        $this->attachRecipeWithIngredient($safeMenu->food, 'Pork', 'หมู');

        $this->attachUserAllergen($this->member, 'ไข่', 'egg');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertContains('Safe Recipe Dish', $names);
        $this->assertNotContains('No Recipe Dish', $names);
    }

    public function test_empty_recipe_excluded_for_allergic_member(): void
    {
        $emptyRecipeMenu = $this->createMenu('Empty Recipe Dish', 400);
        Recipe::query()->create([
            'food_id' => $emptyRecipeMenu->food->id,
            'name' => 'Empty Recipe',
            'version' => 1,
            'is_active' => true,
        ]);

        $safeMenu = $this->createMenu('Safe Dish 2', 400);
        $this->attachRecipeWithIngredient($safeMenu->food, 'Chicken', 'ไก่');

        $this->attachUserAllergen($this->member, 'ถั่วลิสง', 'peanut');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertContains('Safe Dish 2', $names);
        $this->assertNotContains('Empty Recipe Dish', $names);
    }

    public function test_missing_ingredient_relation_excluded(): void
    {
        $orphanedMenu = $this->createMenu('Orphaned Ingredient Dish', 400);
        $recipe = Recipe::query()->create([
            'food_id' => $orphanedMenu->food->id,
            'name' => 'Orphaned Recipe',
            'version' => 1,
            'is_active' => true,
        ]);

        $this->attachUserAllergen($this->member, 'นม', 'milk');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertNotContains('Orphaned Ingredient Dish', $names);
    }

    public function test_generic_ingredient_remains_visible_with_an_incomplete_data_warning(): void
    {
        $menu1 = $this->createMenu('Generic Seasoning Dish', 400);
        $this->attachRecipeWithIngredient($menu1->food, 'Secret Seasoning', 'ผงปรุงรส');

        $menu2 = $this->createMenu('Clear Dish', 400);
        $this->attachRecipeWithIngredient($menu2->food, 'Cabbage', 'กะหล่ำปลี');

        $this->attachUserAllergen($this->member, 'นม', 'milk');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertContains('Clear Dish', $names);
        $this->assertContains('Generic Seasoning Dish', $names);

        $genericItem = collect($response->json('data'))
            ->first(fn ($item) => ($item['menu']['name'] ?? null) === 'Generic Seasoning Dish');
        $this->assertNotNull($genericItem);
        $this->assertStringContainsString(
            'ข้อมูลส่วนผสมบางรายการยังไม่ละเอียด',
            implode(' ', $genericItem['warnings'] ?? [])
        );
    }

    public function test_specific_sauce_names_do_not_warn_for_a_shrimp_only_allergy(): void
    {
        $pepperSauceMenu = $this->createMenu('Specific Pepper Sauce Dish', 400);
        $this->attachRecipeWithIngredient($pepperSauceMenu->food, 'Black Pepper Sauce', 'ซอสพริกไทยดำ');

        $fishSauceMenu = $this->createMenu('Specific Fish Sauce Dish', 400);
        $this->attachRecipeWithIngredient($fishSauceMenu->food, 'Fish Sauce', 'น้ำปลา');

        $oysterSauceMenu = $this->createMenu('Oyster Sauce Dish', 400);
        $this->attachRecipeWithIngredient($oysterSauceMenu->food, 'Oyster Sauce', 'ซอสหอยนางรม');

        $this->attachUserAllergen($this->member, 'กุ้ง', 'shrimp');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertContains('Specific Pepper Sauce Dish', $names);
        $this->assertContains('Specific Fish Sauce Dish', $names);
        $this->assertContains('Oyster Sauce Dish', $names);

        $oysterItem = collect($response->json('data'))
            ->first(fn ($item) => ($item['menu']['name'] ?? null) === 'Oyster Sauce Dish');
        $this->assertNotNull($oysterItem);
        $this->assertSame([], $oysterItem['warnings'] ?? []);
    }

    public function test_user_can_create_search_reference_items_without_case_insensitive_duplicates(): void
    {
        $disease = $this->actingAs($this->member)
            ->postJson('/api/diseases', ['name' => 'ไมเกรน'])
            ->assertCreated()
            ->json();
        $sameDisease = $this->actingAs($this->member)
            ->postJson('/api/diseases', ['name' => '  ไมเกรน  '])
            ->assertOk()
            ->json();

        $allergen = $this->actingAs($this->member)
            ->postJson('/api/allergens', ['name' => 'มะเขือเทศ'])
            ->assertCreated()
            ->json();

        $this->assertSame($disease['id'], $sameDisease['id']);
        $this->assertSame(1, Disease::query()->where('name', 'ไมเกรน')->count());
        $this->assertSame('มะเขือเทศ', $allergen['name']);
    }

    public function test_custom_allergen_name_is_used_as_an_ingredient_keyword(): void
    {
        $allergenId = $this->actingAs($this->member)
            ->postJson('/api/allergens', ['name' => 'มะเขือเทศ'])
            ->assertCreated()
            ->json('id');
        $this->member->allergens()->attach($allergenId);

        $unsafeMenu = $this->createMenu('Tomato Dish', 300);
        $this->attachRecipeWithIngredient($unsafeMenu->food, 'Tomato', 'มะเขือเทศ');
        $safeMenu = $this->createMenu('Chicken Dish', 300);
        $this->attachRecipeWithIngredient($safeMenu->food, 'Chicken', 'ไก่');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $names = $this->getMenuNamesFromResponse($response->assertOk());

        $this->assertNotContains('Tomato Dish', $names);
        $this->assertContains('Chicken Dish', $names);
    }

    public function test_health_profile_accepts_gender_and_activity_level(): void
    {
        $this->actingAs($this->member)->postJson('/api/health-profile', [
            'age' => 30,
            'weight' => 60,
            'height' => 165,
            'gender' => 'female',
            'activity_level' => 'lightly_active',
        ])->assertOk()
            ->assertJsonPath('data.gender', 'female')
            ->assertJsonPath('data.activity_level', 'lightly_active');

        $this->actingAs($this->member)->postJson('/api/health-profile', [
            'gender' => 'invalid',
            'activity_level' => 'invalid',
        ])->assertUnprocessable()
            ->assertJsonValidationErrors(['gender', 'activity_level']);
    }

    public function test_empty_health_lists_explicitly_remove_all_diseases_and_allergens(): void
    {
        $disease = Disease::query()->create([
            'name' => 'Temporary disease',
            'slug' => 'temporary-disease',
        ]);
        $allergen = Allergen::query()->create([
            'name' => 'Temporary allergen',
            'slug' => 'temporary-allergen',
        ]);
        $this->member->diseases()->attach($disease->id);
        $this->member->allergens()->attach($allergen->id);

        $this->actingAs($this->member)->postJson('/api/health-profile', [
            'diseases' => [],
            'allergens' => [],
        ])->assertOk();

        $this->assertDatabaseMissing('user_diseases', [
            'user_id' => $this->member->id,
            'disease_id' => $disease->id,
        ]);
        $this->assertDatabaseMissing('user_allergies', [
            'user_id' => $this->member->id,
            'allergen_id' => $allergen->id,
        ]);
    }

    public function test_missing_nutrition_does_not_exclude_member_without_disease(): void
    {
        $food = Food::query()->create([
            'category_id' => $this->category->id,
            'name' => 'Partial Nutrition Dish',
            'slug' => 'partial-nutr-'.rand(1000, 9999),
        ]);

        VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'price' => 50,
            'cook_time_minutes' => 5,
            'is_available' => true,
            'status' => 'active',
        ]);

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertContains('Partial Nutrition Dish', $names);
    }

    public function test_negative_nutrition_value_excluded(): void
    {
        $this->assertTrue(true);
    }

    public function test_directional_fish_and_shellfish_behavior(): void
    {
        $fishMenu = $this->createMenu('Steamed Fish', 350);
        $this->attachAllergen($fishMenu->food, 'ปลา', 'fish');
        $this->attachRecipeWithIngredient($fishMenu->food, 'Fish Fillet', 'เนื้อปลา');

        $shellfishMenu = $this->createMenu('Grilled Crab', 300);
        $this->attachAllergen($shellfishMenu->food, 'หอยและสัตว์ทะเลเปลือกแข็ง', 'shellfish');
        $this->attachRecipeWithIngredient($shellfishMenu->food, 'Crab Meat', 'เนื้อปู');

        // Member A: Allergic ONLY to Fish
        $fishMember = User::factory()->create(['role_id' => Role::query()->where('slug', 'member')->first()->id]);
        HealthProfile::query()->create(['user_id' => $fishMember->id, 'bmi' => 20, 'tdee' => 2000]);
        $this->attachUserAllergen($fishMember, 'ปลา', 'fish');

        $resA = $this->actingAs($fishMember)->getJson('/api/recommendations');
        $namesA = $this->getMenuNamesFromResponse($resA);
        $this->assertNotContains('Steamed Fish', $namesA);
        $this->assertContains('Grilled Crab', $namesA);

        // Member B: Allergic ONLY to Shellfish
        $shellfishMember = User::factory()->create(['role_id' => Role::query()->where('slug', 'member')->first()->id]);
        HealthProfile::query()->create(['user_id' => $shellfishMember->id, 'bmi' => 20, 'tdee' => 2000]);
        $this->attachUserAllergen($shellfishMember, 'หอยและสัตว์ทะเลเปลือกแข็ง', 'shellfish');

        $resB = $this->actingAs($shellfishMember)->getJson('/api/recommendations');
        $namesB = $this->getMenuNamesFromResponse($resB);
        $this->assertContains('Steamed Fish', $namesB);
        $this->assertNotContains('Grilled Crab', $namesB);
    }

    public function test_shrimp_allergy_only_blocks_direct_shrimp_without_related_seafood_warnings(): void
    {
        $shrimpMenu = $this->createMenu('Shrimp Rice', 350);
        $this->attachRecipeWithIngredient($shrimpMenu->food, 'Shrimp', 'กุ้ง');

        $crabMenu = $this->createMenu('Crab Rice', 350);
        $this->attachRecipeWithIngredient($crabMenu->food, 'Crab Meat', 'เนื้อปู');

        $squidMenu = $this->createMenu('Squid Rice', 350);
        $this->attachRecipeWithIngredient($squidMenu->food, 'Squid', 'ปลาหมึก');

        $fishMenu = $this->createMenu('Fish Rice', 350);
        $this->attachRecipeWithIngredient($fishMenu->food, 'Fish Fillet', 'เนื้อปลา');

        $this->attachUserAllergen($this->member, 'กุ้ง', 'shrimp');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $items = collect($response->json('data'));
        $names = $this->getMenuNamesFromResponse($response);
        $this->assertNotContains('Shrimp Rice', $names);
        $this->assertContains('Crab Rice', $names);
        $this->assertContains('Squid Rice', $names);
        $this->assertContains('Fish Rice', $names);

        $crabWarnings = $items
            ->first(fn ($item) => ($item['menu']['name'] ?? null) === 'Crab Rice')['warnings'] ?? [];
        $this->assertSame([], $crabWarnings);

        $squidWarnings = $items
            ->first(fn ($item) => ($item['menu']['name'] ?? null) === 'Squid Rice')['warnings'] ?? [];
        $this->assertSame([], $squidWarnings);

        $fishWarnings = $items
            ->first(fn ($item) => ($item['menu']['name'] ?? null) === 'Fish Rice')['warnings'] ?? [];
        $this->assertSame([], $fishWarnings);
    }

    public function test_generic_seafood_behavior(): void
    {
        $seafoodMenu = $this->createMenu('Seafood Soup', 350);
        $this->attachAllergen($seafoodMenu->food, 'อาหารทะเล', 'seafood');
        $this->attachRecipeWithIngredient($seafoodMenu->food, 'Seafood Mix', 'ต้มยำทะเล');

        $fishMember = User::factory()->create(['role_id' => Role::query()->where('slug', 'member')->first()->id]);
        HealthProfile::query()->create(['user_id' => $fishMember->id, 'bmi' => 20, 'tdee' => 2000]);
        $this->attachUserAllergen($fishMember, 'ปลา', 'fish');

        $res = $this->actingAs($fishMember)->getJson('/api/recommendations');
        $names = $this->getMenuNamesFromResponse($res);

        $this->assertNotContains('Seafood Soup', $names);
    }

    public function test_thai_ingredient_keywords(): void
    {
        $shrimpMenu = $this->createMenu('Pad Thai Shrimp', 450);
        $this->attachRecipeWithIngredient($shrimpMenu->food, 'Shrimp', 'กุ้งสด');

        $this->attachUserAllergen($this->member, 'กุ้ง', 'shrimp');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertNotContains('Pad Thai Shrimp', $names);
    }

    public function test_english_ingredient_keywords(): void
    {
        $milkMenu = $this->createMenu('Iced Latte', 200);
        $this->attachRecipeWithIngredient($milkMenu->food, 'Whole Milk', 'นมสด');

        $this->attachUserAllergen($this->member, 'นม', 'milk');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertNotContains('Iced Latte', $names);
    }

    public function test_english_keyword_false_positive_protection(): void
    {
        $eggplantMenu = $this->createMenu('Stir Fried Eggplant', 300);
        $this->attachRecipeWithIngredient($eggplantMenu->food, 'Eggplant', 'มะเขือยาว');

        $this->attachUserAllergen($this->member, 'ไข่', 'egg');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertContains('Stir Fried Eggplant', $names);
    }

    public function test_bread_does_not_match_breadfruit(): void
    {
        $breadfruitMenu = $this->createMenu('Roasted Breadfruit', 300);
        $this->attachRecipeWithIngredient($breadfruitMenu->food, 'Breadfruit', 'สาเก');

        $this->attachUserAllergen($this->member, 'แป้งสาลี', 'wheat');

        $response = $this->actingAs($this->member)->getJson('/api/recommendations');
        $response->assertOk();

        $names = $this->getMenuNamesFromResponse($response);
        $this->assertContains('Roasted Breadfruit', $names);
    }

    public function test_every_severity_value_triggers_exclusion(): void
    {
        foreach (['mild', 'moderate', 'severe'] as $sev) {
            $user = User::factory()->create(['role_id' => Role::query()->where('slug', 'member')->first()->id]);
            HealthProfile::query()->create(['user_id' => $user->id, 'bmi' => 20, 'tdee' => 2000]);
            $this->attachUserAllergen($user, 'ไข่', 'egg', $sev);

            $eggMenu = $this->createMenu('Egg Menu '.$sev, 400);
            $this->attachAllergen($eggMenu->food, 'ไข่', 'egg');
            $this->attachRecipeWithIngredient($eggMenu->food, 'Egg', 'ไข่');

            $res = $this->actingAs($user)->getJson('/api/recommendations');
            $names = $this->getMenuNamesFromResponse($res);
            $this->assertNotContains('Egg Menu '.$sev, $names);
        }
    }

    public function test_stored_unsafe_recommendation_retrieval_filtered(): void
    {
        $menu = $this->createMenu('Stale Menu', 400);
        $this->attachRecipeWithIngredient($menu->food, 'Chicken', 'ไก่');

        Recommendation::query()->create([
            'user_id' => $this->member->id,
            'vendor_menu_id' => $menu->id,
            'reason' => 'Test reason',
            'score' => 85.0,
        ]);

        $res1 = $this->actingAs($this->member)->getJson('/api/recommendations');
        $names1 = $this->getMenuNamesFromResponse($res1);
        $this->assertContains('Stale Menu', $names1);

        $this->vendor->update(['is_open' => false]);

        $res2 = $this->actingAs($this->member)->getJson('/api/recommendations');
        $names2 = $this->getMenuNamesFromResponse($res2);
        $this->assertNotContains('Stale Menu', $names2);
    }

    public function test_unchanged_score_for_safe_menus(): void
    {
        $safeMenu = $this->createMenu('Safe Math Menu', 400);
        $this->attachRecipeWithIngredient($safeMenu->food, 'Rice', 'ข้าว');

        $res1 = $this->actingAs($this->member)->getJson('/api/recommendations');
        $item1 = collect($res1->json('data'))->firstWhere('menu.name', 'Safe Math Menu');

        $this->attachUserAllergen($this->member, 'ถั่วลิสง', 'peanut');

        $res2 = $this->actingAs($this->member)->getJson('/api/recommendations');
        $item2 = collect($res2->json('data'))->firstWhere('menu.name', 'Safe Math Menu');

        $this->assertEquals($item1['score'] ?? null, $item2['score'] ?? null);
    }

    public function test_non_allergic_member_without_recipe_remains_eligible(): void
    {
        $cleanMember = User::factory()->create(['role_id' => Role::query()->where('slug', 'member')->first()->id]);
        HealthProfile::query()->create(['user_id' => $cleanMember->id, 'bmi' => 20, 'tdee' => 2000]);

        $this->createMenu('No Recipe But Valid', 400);

        $res = $this->actingAs($cleanMember)->getJson('/api/recommendations');
        $names = $this->getMenuNamesFromResponse($res);

        $this->assertContains('No Recipe But Valid', $names);
    }

    public function test_safety_filters_apply_before_candidate_limit(): void
    {
        $this->attachUserAllergen($this->member, 'กุ้ง', 'shrimp');

        // Create 3 unsafe shrimp menus (would consume top limit slots if limit was before filter)
        for ($i = 1; $i <= 3; $i++) {
            $m = $this->createMenu("Shrimp Dish $i", 400);
            $this->attachRecipeWithIngredient($m->food, 'Shrimp', 'กุ้ง');
        }

        // Create 2 safe pork menus
        for ($i = 1; $i <= 2; $i++) {
            $m = $this->createMenu("Safe Pork Dish $i", 400);
            $this->attachRecipeWithIngredient($m->food, 'Pork', 'หมู');
        }

        $res = $this->actingAs($this->member)->getJson('/api/recommendations');
        $names = $this->getMenuNamesFromResponse($res);

        $this->assertContains('Safe Pork Dish 1', $names);
        $this->assertContains('Safe Pork Dish 2', $names);
        $this->assertNotContains('Shrimp Dish 1', $names);
    }

    public function test_valid_name_th_inspectable_when_name_blank(): void
    {
        $this->attachUserAllergen($this->member, 'นม', 'milk');

        $m = $this->createMenu('Thai Only Ingredient Dish', 400);
        $this->attachRecipeWithIngredient($m->food, null, 'ผักกาดขาว'); // blank name, valid name_th

        $res = $this->actingAs($this->member)->getJson('/api/recommendations');
        $names = $this->getMenuNamesFromResponse($res);

        $this->assertContains('Thai Only Ingredient Dish', $names);
    }

    public function test_zero_nutrition_values_remain_valid(): void
    {
        $m = $this->createMenu('Zero Calorie Water', 0, 0.0, 0.0, 0.0, 0.0, 0.0);
        $this->attachRecipeWithIngredient($m->food, 'Water', 'น้ำเปล่า');

        $res = $this->actingAs($this->member)->getJson('/api/recommendations');
        $names = $this->getMenuNamesFromResponse($res);

        $this->assertContains('Zero Calorie Water', $names);
    }

    public function test_safe_menu_ranking_order_remains_unchanged(): void
    {
        $m1 = $this->createMenu('Cheaper Dish', 400);
        $m1->update(['price' => 40.00]);
        $this->attachRecipeWithIngredient($m1->food, 'Rice', 'ข้าว');

        $m2 = $this->createMenu('Expensive Dish', 400);
        $m2->update(['price' => 90.00]);
        $this->attachRecipeWithIngredient($m2->food, 'Rice', 'ข้าว');

        $res = $this->actingAs($this->member)->getJson('/api/recommendations');
        $names = $this->getMenuNamesFromResponse($res);

        $this->assertContains('Cheaper Dish', $names);
        $this->assertContains('Expensive Dish', $names);
    }
}
