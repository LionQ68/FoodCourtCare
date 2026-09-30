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
use App\Models\IngredientNutrientValue;
use App\Models\NutrientDefinition;
use App\Models\Nutrition;
use App\Models\NutritionSource;
use App\Models\Recipe;
use App\Models\RecipeIngredient;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

/**
 * Phase 12G.4A — Backend Home Recommendation Groups Feature Tests
 */
class HomeRecommendationGroupsTest extends TestCase
{
    use RefreshDatabase;

    private User $member;

    private Vendor $vendor;

    private IngredientCategory $ingredientCategory;

    private NutritionSource $source;

    private array $categories = [];

    protected function setUp(): void
    {
        parent::setUp();

        $memberRole = Role::query()->create(['name' => 'Member', 'slug' => 'member']);
        $vendorRole = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);

        $vendorUser = User::factory()->create(['role_id' => $vendorRole->id]);
        $this->member = User::factory()->create(['role_id' => $memberRole->id, 'name' => 'Home Member']);

        HealthProfile::query()->create([
            'user_id' => $this->member->id,
            'height' => 170,
            'weight' => 70,
            'age' => 30,
            'gender' => 'male',
            'activity_level' => 'moderately_active',
            'bmi' => 24.2,
            'tdee' => 2200,
        ]);

        $this->vendor = Vendor::query()->create([
            'user_id' => $vendorUser->id,
            'name' => 'Home Group Stall',
            'slug' => 'home-group-stall',
            'is_open' => true,
            'is_active' => true,
        ]);

        $this->ingredientCategory = IngredientCategory::query()->create(['name' => 'General']);
        $this->source = NutritionSource::query()->create(['name' => 'USDA', 'publisher' => 'USDA', 'is_active' => true]);

        // Standard Category Setup
        foreach ([
            'healthy-food' => 'อาหารเพื่อสุขภาพ',
            'made-to-order' => 'อาหารตามสั่ง',
            'curry-on-rice' => 'ข้าวราดแกง',
            'noodles' => 'ก๋วยเตี๋ยวและเส้น',
            'drinks-desserts' => 'เครื่องดื่มและของหวาน',
            'snacks' => 'ของทานเล่น',
            'unknown-category' => 'หมวดหมู่อื่นๆ',
        ] as $slug => $name) {
            $this->categories[$slug] = Category::query()->create([
                'name' => $name,
                'slug' => $slug,
                'is_active' => true,
            ]);
        }
    }

    private function createMenu(
        string $name,
        string $categorySlug = 'made-to-order',
        int $calories = 400,
        float $protein = 15.0,
        float $carbs = 50.0,
        float $fat = 10.0,
        float $sugar = 5.0,
        float $sodium = 500.0,
        float $price = 60.0,
        int $cookTime = 10
    ): VendorMenu {
        $cat = $this->categories[$categorySlug] ?? $this->categories['made-to-order'];

        $food = Food::query()->create([
            'name' => $name,
            'slug' => Str::slug($name).'-'.Str::random(5),
            'category_id' => $cat->id,
            'is_active' => true,
        ]);

        $nutrition = Nutrition::query()->create([
            'food_id' => $food->id,
            'nutrition_source_id' => $this->source->id,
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
            'version_number' => 1,
            'name' => $name,
            'is_current' => true,
            'is_active' => true,
        ]);

        $menu = VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'name' => $name,
            'price' => $price,
            'cook_time_minutes' => $cookTime,
            'status' => 'active',
            'is_available' => true,
            'is_active' => true,
        ]);

        $ingredient = Ingredient::query()->create([
            'name' => 'Base Ingredient '.$name,
            'slug' => Str::slug('Base Ingredient '.$name).'-'.Str::random(5),
            'category_id' => $this->ingredientCategory->id,
            'ingredient_category_id' => $this->ingredientCategory->id,
            'base_unit' => 'g',
        ]);

        Nutrition::query()->create([
            'ingredient_id' => $ingredient->id,
            'nutrition_source_id' => $this->source->id,
            'calories' => $calories,
            'protein' => $protein,
            'carbs' => $carbs,
            'fat' => $fat,
            'sugar' => $sugar,
            'sodium' => $sodium,
        ]);

        $recipe = Recipe::query()->create([
            'food_id' => $food->id,
            'vendor_menu_id' => $menu->id,
            'name' => 'Recipe for '.$name,
            'version' => 1,
            'is_active' => true,
        ]);

        RecipeIngredient::query()->create([
            'recipe_id' => $recipe->id,
            'ingredient_id' => $ingredient->id,
            'quantity' => 100,
            'unit' => 'g',
            'converted_quantity_g' => 100,
        ]);

        return $menu;
    }

    public function test_unauthenticated_access_is_rejected(): void
    {
        $res = $this->getJson('/api/recommendations/home');
        $res->assertUnauthorized();
    }

    public function test_home_endpoint_returns_expected_json_structure(): void
    {
        $this->createMenu('Chicken Rice', 'made-to-order', 450);
        $this->createMenu('Iced Tea', 'drinks-desserts', 150);

        $res = $this->actingAs($this->member)->getJson('/api/recommendations/home');
        $res->assertOk();

        $res->assertJsonStructure([
            'success',
            'message',
            'data' => [
                'meals',
                'drinks_desserts_snacks',
                'other',
            ],
            'meta' => [
                'meal_limit',
                'secondary_limit',
                'other_limit',
            ],
        ]);

        $this->assertNull($res->json('meta.meal_limit'));
        $this->assertEquals(6, $res->json('meta.secondary_limit'));
        $this->assertEquals(6, $res->json('meta.other_limit'));
    }

    public function test_meal_located_below_top_beverages_still_appears_in_meals_group(): void
    {
        // Create 7 high-scoring beverages
        for ($i = 1; $i <= 7; $i++) {
            $this->createMenu("Top Drink {$i}", 'drinks-desserts', 380, 20, 40, 8, 2, 350);
        }

        // Create 1 high-scoring meal
        $meal = $this->createMenu('Healthy Steamed Chicken', 'healthy-food', 400, 25, 45, 10, 3, 400);

        $res = $this->actingAs($this->member)->getJson('/api/recommendations/home');
        $res->assertOk();

        $meals = $res->json('data.meals');
        $this->assertNotEmpty($meals);
        $this->assertEquals($meal->id, $meals[0]['menu_id']);
    }

    public function test_group_order_uses_nutrition_suitability_ranking(): void
    {
        $meal1 = $this->createMenu('Optimal Meal A', 'made-to-order', 420, 25, 45, 10, 3, 400);
        $meal2 = $this->createMenu('High Sodium Meal B', 'made-to-order', 750, 10, 80, 25, 20, 1400);

        $res = $this->actingAs($this->member)->getJson('/api/recommendations/home');
        $res->assertOk();

        $meals = $res->json('data.meals');
        $this->assertCount(2, $meals);
        $this->assertEquals($meal1->id, $meals[0]['menu_id']);
        $this->assertEquals($meal2->id, $meals[1]['menu_id']);
        $this->assertArrayHasKey('score', $meals[0]);
        $this->assertArrayHasKey('score_breakdown', $meals[0]);
        $this->assertGreaterThan($meals[1]['score'], $meals[0]['score']);
    }

    public function test_unknown_categories_appear_only_in_other_group(): void
    {
        $this->createMenu('Unknown Exotic Dish', 'unknown-category', 400, 20, 40, 10, 4, 500);

        $res = $this->actingAs($this->member)->getJson('/api/recommendations/home');
        $res->assertOk();

        $this->assertEmpty($res->json('data.meals'));
        $this->assertEmpty($res->json('data.drinks_desserts_snacks'));
        $this->assertCount(1, $res->json('data.other'));
        $this->assertEquals('Unknown Exotic Dish', $res->json('data.other.0.menu.name'));
    }

    public function test_no_item_appears_in_more_than_one_group(): void
    {
        $this->createMenu('Meal 1', 'made-to-order', 400);
        $this->createMenu('Drink 1', 'drinks-desserts', 150);
        $this->createMenu('Other 1', 'unknown-category', 300);

        $res = $this->actingAs($this->member)->getJson('/api/recommendations/home');
        $res->assertOk();

        $mealIds = array_column($res->json('data.meals'), 'menu_id');
        $drinkIds = array_column($res->json('data.drinks_desserts_snacks'), 'menu_id');
        $otherIds = array_column($res->json('data.other'), 'menu_id');

        $this->assertEmpty(array_intersect($mealIds, $drinkIds));
        $this->assertEmpty(array_intersect($mealIds, $otherIds));
        $this->assertEmpty(array_intersect($drinkIds, $otherIds));
    }

    public function test_meal_group_returns_every_compatible_item_without_a_limit(): void
    {
        for ($i = 1; $i <= 10; $i++) {
            $this->createMenu("Meal {$i}", 'made-to-order', 400 + $i);
        }

        $res = $this->actingAs($this->member)->getJson('/api/recommendations/home');
        $res->assertOk();

        $this->assertCount(10, $res->json('data.meals'));
        $this->assertNull($res->json('meta.meal_limit'));
    }

    public function test_home_meals_do_not_warn_for_indirect_shrimp_related_ingredients(): void
    {
        $shrimp = Allergen::query()->create([
            'name' => 'Shrimp',
            'slug' => 'shrimp',
            'description' => 'Shrimp',
        ]);
        $this->member->allergens()->attach($shrimp->id);

        $cautionedMenu = $this->createMenu('Crab Rice', 'made-to-order', 400);
        $cautionedMenu->food->activeRecipe->ingredients->first()->ingredient->update([
            'name' => 'Crab meat',
        ]);

        $safeMenus = [];
        for ($i = 1; $i <= 6; $i++) {
            $safeMenus[] = $this->createMenu("Safe Meal {$i}", 'made-to-order', 400 + $i);
        }

        $res = $this->actingAs($this->member)->getJson('/api/recommendations/home');
        $res->assertOk();

        $meals = $res->json('data.meals');
        $this->assertCount(7, $meals);
        $crabItem = collect($meals)
            ->first(fn ($item) => ($item['menu_id'] ?? null) === $cautionedMenu->id);
        $this->assertNotNull($crabItem);
        $this->assertSame([], $crabItem['warnings'] ?? []);
    }

    public function test_price_and_cooking_time_have_zero_influence_on_group_ranking(): void
    {
        $m1 = $this->createMenu('Expensive Slow Healthy', 'made-to-order', 420, 25, 40, 10, 3, 400, 200.0, 30);
        $m2 = $this->createMenu('Cheap Fast Unhealthy', 'made-to-order', 800, 8, 90, 30, 25, 1400, 30.0, 3);

        $res = $this->actingAs($this->member)->getJson('/api/recommendations/home');
        $res->assertOk();

        $meals = $res->json('data.meals');
        $this->assertEquals($m1->id, $meals[0]['menu_id']);
        $this->assertEquals($m2->id, $meals[1]['menu_id']);
    }

    public function test_allergen_conflicting_menus_remain_excluded(): void
    {
        $allergen = Allergen::query()->create(['name' => 'Seafood', 'slug' => 'seafood', 'description' => 'Seafood']);
        $this->member->allergens()->attach($allergen->id);

        $safeMenu = $this->createMenu('Safe Rice', 'made-to-order', 400);
        $unsafeMenu = $this->createMenu('Seafood Soup', 'made-to-order', 400);
        $unsafeMenu->food->allergens()->attach($allergen->id);

        $res = $this->actingAs($this->member)->getJson('/api/recommendations/home');
        $res->assertOk();

        $mealIds = array_column($res->json('data.meals'), 'menu_id');
        $this->assertContains($safeMenu->id, $mealIds);
        $this->assertNotContains($unsafeMenu->id, $mealIds);
    }

    public function test_recommendation_endpoint_returns_filter_contract(): void
    {
        $this->createMenu('Standard Menu', 'made-to-order', 400);

        $res = $this->actingAs($this->member)->getJson('/api/recommendations');
        $res->assertOk();

        $res->assertJsonStructure([
            'data' => [
                '*' => [
                    'id',
                    'user_id',
                    'menu_id',
                    'reason',
                    'filter_basis',
                    'matched_conditions',
                    'score',
                    'recommendation_score',
                    'score_breakdown',
                    'ranking_basis',
                    'algorithm_version',
                    'menu',
                ],
            ],
            'links',
            'meta',
        ]);

        $this->assertSame($res->json('data.0.score'), $res->json('data.0.recommendation_score'));
        $this->assertSame(
            '13A-NutritionSuitabilityRank',
            $res->json('data.0.algorithm_version')
        );
    }

    public function test_menu_nutrition_impact_projects_selected_quantity_against_daily_goal(): void
    {
        $menu = $this->createMenu(
            'Nutrition Impact Meal',
            'made-to-order',
            400,
            20,
            45,
            10,
            4,
            450
        );
        $ingredientId = $menu->food->activeRecipe->ingredients->first()->ingredient_id;
        IngredientNutrientValue::query()->create([
            'ingredient_id' => $ingredientId,
            'nutrient_definition_id' => NutrientDefinition::query()
                ->where('code', 'calcium')
                ->value('id'),
            'value' => 50,
            'status' => 'available',
        ]);

        $res = $this->actingAs($this->member)->postJson(
            "/api/menus/{$menu->id}/nutrition-impact",
            ['quantity' => 2]
        );

        $res->assertOk()
            ->assertJsonPath('nutrition_available', true)
            ->assertJsonPath('quantity', 2)
            ->assertJsonPath('today.calories', 0)
            ->assertJsonPath('menu_nutrition.calories', 800)
            ->assertJsonPath('menu_nutrition.protein', 40)
            ->assertJsonCount(26, 'menu_nutrient_values')
            ->assertJsonPath('menu_nutrient_values.6.code', 'calcium')
            ->assertJsonPath('menu_nutrient_values.6.value', 100)
            ->assertJsonPath('after_menu.calories', 800)
            ->assertJsonPath('remaining_after.calories', 1707)
            ->assertJsonPath('profile_complete', true)
            ->assertJsonPath('health_assessment.status', 'safe');

        $this->assertEqualsWithDelta(
            31.9,
            (float) $res->json('percent_after.calories'),
            0.1
        );
    }

    public function test_menu_nutrition_impact_returns_direct_allergy_conflict(): void
    {
        $shrimp = Allergen::query()->create([
            'name' => 'Shrimp',
            'slug' => 'shrimp',
            'description' => 'Shrimp',
        ]);
        $this->member->allergens()->attach($shrimp->id);
        $menu = $this->createMenu('Shrimp Rice');
        $menu->food->activeRecipe->ingredients->first()->ingredient->update([
            'name' => 'Shrimp',
        ]);

        $res = $this->actingAs($this->member)->postJson(
            "/api/menus/{$menu->id}/nutrition-impact",
            ['quantity' => 1]
        );

        $res->assertOk()
            ->assertJsonPath('health_assessment.status', 'conflict')
            ->assertJsonPath('health_assessment.allergy_conflicts.0', 'Shrimp');
    }

    public function test_menu_nutrition_impact_does_not_warn_for_crab_with_shrimp_only_allergy(): void
    {
        $shrimp = Allergen::query()->create([
            'name' => 'Shrimp',
            'slug' => 'shrimp',
            'description' => 'Shrimp',
        ]);
        $this->member->allergens()->attach($shrimp->id);
        $menu = $this->createMenu('Crab Rice');
        $menu->food->activeRecipe->ingredients->first()->ingredient->update([
            'name' => 'Crab meat',
        ]);

        $res = $this->actingAs($this->member)->postJson(
            "/api/menus/{$menu->id}/nutrition-impact",
            ['quantity' => 1]
        );

        $res->assertOk()
            ->assertJsonPath('health_assessment.status', 'safe')
            ->assertJsonPath('health_assessment.allergy_conflicts', [])
            ->assertJsonPath('health_assessment.cautions', []);
    }

    public function test_menu_nutrition_impact_detects_new_tree_nut_allergen_from_ingredient(): void
    {
        $treeNut = Allergen::query()->firstOrCreate(['slug' => 'tree-nut'], [
            'name' => 'ถั่วเปลือกแข็ง (Tree Nuts)',
            'slug' => 'tree-nut',
            'description' => 'Tree nuts',
        ]);
        $this->member->allergens()->attach($treeNut->id);
        $menu = $this->createMenu('Almond Salad');
        $menu->food->activeRecipe->ingredients->first()->ingredient->update([
            'name' => 'Almond, raw',
            'name_th' => 'อัลมอนด์ดิบ',
        ]);

        $res = $this->actingAs($this->member)->postJson(
            "/api/menus/{$menu->id}/nutrition-impact",
            ['quantity' => 1]
        );

        $res->assertOk()
            ->assertJsonPath('health_assessment.status', 'conflict')
            ->assertJsonPath(
                'health_assessment.allergy_conflicts.0',
                'ถั่วเปลือกแข็ง (Tree Nuts)'
            );
    }

    public function test_disease_without_automatic_rule_is_a_caution_not_a_false_conflict(): void
    {
        $anemia = Disease::query()->firstOrCreate(['slug' => 'anemia'], [
            'name' => 'ภาวะโลหิตจาง (Anemia)',
            'slug' => 'anemia',
            'description' => 'Profile tracking only',
        ]);
        $this->member->diseases()->attach($anemia->id);
        $menu = $this->createMenu('Balanced Rice');

        $res = $this->actingAs($this->member)->postJson(
            "/api/menus/{$menu->id}/nutrition-impact",
            ['quantity' => 1]
        );

        $res->assertOk()
            ->assertJsonPath('health_assessment.status', 'caution')
            ->assertJsonPath('health_assessment.disease_conflicts', [])
            ->assertJsonFragment([
                'cautions' => [
                    'ยังไม่มีเกณฑ์คัดกรองเมนูอัตโนมัติสำหรับ ภาวะโลหิตจาง (Anemia); โปรดใช้คำแนะนำของแพทย์หรือนักกำหนดอาหาร',
                ],
            ]);

        $recommendations = $this->actingAs($this->member)
            ->getJson('/api/recommendations/home');
        $recommendations->assertOk()
            ->assertJsonPath(
                'data.meals.0.reason',
                'มีโรคประจำตัวที่ยังไม่มีเกณฑ์คัดกรองเมนูอัตโนมัติ'
            );
    }

    public function test_menu_nutrition_impact_returns_disease_conflict(): void
    {
        $diabetes = Disease::query()->create([
            'name' => 'โรคเบาหวาน',
            'slug' => 'diabetes',
            'description' => 'Diabetes',
        ]);
        $this->member->diseases()->attach($diabetes->id);
        $menu = $this->createMenu(
            'High Sugar Meal',
            'made-to-order',
            400,
            20,
            45,
            10,
            12,
            450
        );

        $res = $this->actingAs($this->member)->postJson(
            "/api/menus/{$menu->id}/nutrition-impact",
            ['quantity' => 1]
        );

        $res->assertOk()
            ->assertJsonPath('health_assessment.status', 'conflict')
            ->assertJsonPath('health_assessment.disease_conflicts.0', 'โรคเบาหวาน')
            ->assertJsonPath('health_assessment.disease_conflict_details.0.disease', 'โรคเบาหวาน')
            ->assertJsonPath('health_assessment.disease_conflict_details.0.disease_slug', 'diabetes')
            ->assertJsonPath(
                'health_assessment.disease_conflict_details.0.reasons.0',
                'น้ำตาล 12 กรัม/จาน สูงกว่าเกณฑ์ไม่เกิน 8 กรัม/จาน'
            );
    }
}
