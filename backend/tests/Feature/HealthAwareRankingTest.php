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
use App\Models\ManualMeal;
use App\Models\Nutrition;
use App\Models\NutritionSource;
use App\Models\Recipe;
use App\Models\RecipeIngredient;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\GoalCalculationService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

/**
 * Disease and allergy recommendation filtering feature tests.
 */
class HealthAwareRankingTest extends TestCase
{
    use RefreshDatabase;

    private User $memberA;

    private User $memberB;

    private Vendor $vendor;

    private Category $category;

    private IngredientCategory $ingredientCategory;

    private NutritionSource $source;

    protected function setUp(): void
    {
        parent::setUp();

        $memberRole = Role::query()->create(['name' => 'Member', 'slug' => 'member']);
        $vendorRole = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);

        $vendorUser = User::factory()->create(['role_id' => $vendorRole->id]);
        $this->memberA = User::factory()->create(['role_id' => $memberRole->id, 'name' => 'Member A']);
        $this->memberB = User::factory()->create(['role_id' => $memberRole->id, 'name' => 'Member B']);

        HealthProfile::query()->create([
            'user_id' => $this->memberA->id,
            'height' => 170,
            'weight' => 70,
            'age' => 30,
            'gender' => 'male',
            'activity_level' => 'moderately_active',
            'bmi' => 24.2,
            'tdee' => 2200,
        ]);

        HealthProfile::query()->create([
            'user_id' => $this->memberB->id,
            'height' => 165,
            'weight' => 55,
            'age' => 25,
            'gender' => 'female',
            'activity_level' => 'lightly_active',
            'bmi' => 20.2,
            'tdee' => 1800,
        ]);

        $this->vendor = Vendor::query()->create([
            'user_id' => $vendorUser->id,
            'name' => 'Health Ranking Stall',
            'slug' => 'health-ranking-stall',
            'is_open' => true,
            'is_active' => true,
        ]);

        $this->category = Category::query()->create(['name' => 'General', 'slug' => 'general']);
        $this->ingredientCategory = IngredientCategory::query()->create(['name' => 'General']);
        $this->source = NutritionSource::query()->create(['name' => 'USDA', 'publisher' => 'USDA', 'is_active' => true]);
    }

    private function createMenu(
        string $name,
        int $calories = 400,
        float $protein = 15.0,
        float $carbs = 50.0,
        float $fat = 10.0,
        float $sugar = 5.0,
        float $sodium = 500.0,
        float $price = 60.0,
        int $cookTime = 10
    ): VendorMenu {
        $food = Food::query()->create([
            'name' => $name,
            'slug' => Str::slug($name).'-'.Str::random(5),
            'category_id' => $this->category->id,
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

    public function test_changing_price_does_not_change_filter_results(): void
    {
        $menuA = $this->createMenu('Menu A Healthy', 400, 25, 40, 10, 3, 400, 150.0);
        $menuB = $this->createMenu('Menu B Less Healthy', 700, 10, 80, 25, 20, 1200, 50.0);

        $res1 = $this->actingAs($this->memberA)->getJson('/api/recommendations');
        $res1->assertOk();

        $idsBefore = array_column($res1->json('data'), 'menu_id');
        $scoresBefore = array_column($res1->json('data'), 'score', 'menu_id');

        // Mutate price of Menu A from 150 to 250 and Menu B from 50 to 20
        $menuA->update(['price' => 250.0]);
        $menuB->update(['price' => 20.0]);

        $res2 = $this->actingAs($this->memberA)->getJson('/api/recommendations');
        $res2->assertOk();

        $idsAfter = array_column($res2->json('data'), 'menu_id');
        $scoresAfter = array_column($res2->json('data'), 'score', 'menu_id');

        $this->assertSame($idsBefore, $idsAfter);
        $this->assertSame($scoresBefore, $scoresAfter);
    }

    public function test_changing_cooking_time_does_not_change_filter_results(): void
    {
        $menuA = $this->createMenu('Menu A Healthy Slow', 400, 25, 40, 10, 3, 400, 100.0, 25);
        $menuB = $this->createMenu('Menu B Fast Unhealthy', 750, 10, 85, 30, 25, 1300, 40.0, 3);

        $res1 = $this->actingAs($this->memberA)->getJson('/api/recommendations');
        $res1->assertOk();

        $idsBefore = array_column($res1->json('data'), 'menu_id');

        // Mutate cooking time
        $menuA->update(['cook_time_minutes' => 45]);
        $menuB->update(['cook_time_minutes' => 1]);

        $res2 = $this->actingAs($this->memberA)->getJson('/api/recommendations');
        $res2->assertOk();

        $idsAfter = array_column($res2->json('data'), 'menu_id');

        $this->assertSame($idsBefore, $idsAfter);
    }

    public function test_nutrition_ranks_menus_when_member_has_no_disease(): void
    {
        $lessSuitable = $this->createMenu('Unhealthy Cheap Fast', 800, 8, 90, 30, 25, 1400, 35.0, 4);
        $moreSuitable = $this->createMenu('Healthy Expensive Slow', 450, 30, 45, 10, 4, 450, 180.0, 20);

        $res = $this->actingAs($this->memberA)->getJson('/api/recommendations');
        $res->assertOk();

        $this->assertSame([$moreSuitable->id, $lessSuitable->id], array_column($res->json('data'), 'menu_id'));
        $this->assertGreaterThan($res->json('data.1.score'), $res->json('data.0.score'));
    }

    public function test_score_and_nutrition_breakdown_are_returned(): void
    {
        $this->createMenu('Breakdown Menu', 400, 20, 45, 10, 5, 500);

        $res = $this->actingAs($this->memberA)->getJson('/api/recommendations');
        $res->assertOk();

        $item = $res->json('data.0');
        $this->assertArrayHasKey('score', $item);
        $this->assertArrayHasKey('recommendation_score', $item);
        $this->assertArrayHasKey('score_breakdown', $item);
        $this->assertSame($item['score'], $item['recommendation_score']);
        $this->assertSame(
            ['energy', 'protein', 'carbohydrate', 'fat', 'sugar', 'sodium'],
            array_keys($item['score_breakdown'])
        );
        $this->assertSame($item['score'], array_sum($item['score_breakdown']));
        $this->assertSame(
            ['daily_goal', 'consumed_today', 'nutrition_per_serving', 'health_goal'],
            $item['ranking_basis']
        );
        $this->assertSame(['diseases', 'allergies'], $item['filter_basis']);
    }

    public function test_ranking_adapts_to_remaining_nutrition_for_today(): void
    {
        $goal = app(GoalCalculationService::class)->calculateUserGoal($this->memberA)['goal'];
        $largeMeal = $this->createMenu(
            'Large Balanced Meal',
            (int) round($goal['energy'] / 3),
            round($goal['protein'] / 3, 1),
            round($goal['carbohydrate'] / 3, 1),
            round($goal['fat'] / 3, 1),
            round($goal['sugar'] * 0.1, 1),
            round($goal['sodium'] * 0.1)
        );
        $smallMeal = $this->createMenu(
            'Small Balanced Meal',
            (int) round($goal['energy'] / 6),
            round($goal['protein'] / 6, 1),
            round($goal['carbohydrate'] / 6, 1),
            round($goal['fat'] / 6, 1),
            round($goal['sugar'] * 0.02, 1),
            round($goal['sodium'] * 0.02)
        );

        $before = $this->actingAs($this->memberA)->getJson('/api/recommendations');
        $before->assertOk();
        $this->assertSame($largeMeal->id, $before->json('data.0.menu_id'));

        ManualMeal::query()->create([
            'user_id' => $this->memberA->id,
            'name' => 'มื้อก่อนหน้า',
            'eaten_on' => now()->toDateString(),
            'meal_type' => 'breakfast',
            'quantity' => 1,
            'nutrition_snapshot' => [
                'calories' => $goal['energy'] * 5 / 6,
                'protein' => $goal['protein'] * 5 / 6,
                'carbohydrate' => $goal['carbohydrate'] * 5 / 6,
                'fat' => $goal['fat'] * 5 / 6,
                'sugar' => $goal['sugar'] * 5 / 6,
                'sodium' => $goal['sodium'] * 5 / 6,
            ],
            'request_key' => (string) Str::uuid(),
        ]);

        $after = $this->actingAs($this->memberA)->getJson('/api/recommendations');
        $after->assertOk();
        $this->assertSame($smallMeal->id, $after->json('data.0.menu_id'));
        $this->assertGreaterThan($after->json('data.1.score'), $after->json('data.0.score'));
    }

    public function test_recommendation_reasons_contain_only_health_facts(): void
    {
        $this->createMenu('Health Fact Menu', 420, 25, 40, 10, 4, 450);

        $res = $this->actingAs($this->memberA)->getJson('/api/recommendations');
        $res->assertOk();

        $reasons = $res->json('data.0.reasons');
        foreach ($reasons as $reason) {
            $rLower = mb_strtolower($reason);
            $this->assertStringNotContainsString('ราคา', $rLower);
            $this->assertStringNotContainsString('บาท', $rLower);
            $this->assertStringNotContainsString('นาที', $rLower);
            $this->assertStringNotContainsString('คุ้มค่า', $rLower);
            $this->assertStringNotContainsString('เร็ว', $rLower);
        }
    }

    public function test_identical_health_menus_are_ordered_by_stable_menu_id_asc(): void
    {
        $m1 = $this->createMenu('Twin Menu Alpha', 400, 20, 40, 10, 4, 500, 100.0, 15);
        $m2 = $this->createMenu('Twin Menu Beta', 400, 20, 40, 10, 4, 500, 40.0, 5);

        $res = $this->actingAs($this->memberA)->getJson('/api/recommendations');
        $res->assertOk();

        $id1 = $res->json('data.0.menu_id');
        $id2 = $res->json('data.1.menu_id');

        $this->assertLessThan($id2, $id1);
        $this->assertEquals($m1->id, $id1);
        $this->assertEquals($m2->id, $id2);
    }

    public function test_api_exposes_filter_and_nutrition_ranking_metadata(): void
    {
        $this->createMenu('Compatibility Menu', 400);

        $res = $this->actingAs($this->memberA)->getJson('/api/recommendations');
        $res->assertOk();

        $data = $res->json('data.0');
        $this->assertArrayHasKey('id', $data);
        $this->assertArrayHasKey('user_id', $data);
        $this->assertArrayHasKey('menu_id', $data);
        $this->assertArrayHasKey('reason', $data);
        $this->assertArrayHasKey('score', $data);
        $this->assertArrayHasKey('recommendation_score', $data);
        $this->assertArrayHasKey('score_breakdown', $data);
        $this->assertArrayHasKey('ranking_basis', $data);
        $this->assertArrayHasKey('menu', $data);
        $this->assertArrayHasKey('reasons', $data);
        $this->assertArrayHasKey('warnings', $data);
        $this->assertArrayHasKey('algorithm_version', $data);
        $this->assertArrayHasKey('filter_basis', $data);
        $this->assertArrayHasKey('matched_conditions', $data);
        $this->assertEquals('13A-NutritionSuitabilityRank', $data['algorithm_version']);
    }

    public function test_recommendations_filter_by_disease_and_allergy_but_not_selected_health_goal(): void
    {
        $this->memberA->healthProfile->update([
            'notes' => json_encode([
                'health_goal' => 'ควบคุมน้ำหนัก/ลดน้ำหนัก',
            ], JSON_UNESCAPED_UNICODE),
        ]);

        $hypertension = Disease::query()->create([
            'name' => 'โรคความดันโลหิตสูง',
            'slug' => 'hypertension',
        ]);
        $seafood = Allergen::query()->create([
            'name' => 'อาหารทะเล',
            'slug' => 'seafood',
        ]);
        $this->memberA->diseases()->attach($hypertension->id);
        $this->memberA->allergens()->attach($seafood->id);

        $safeMenu = $this->createMenu('Low Sodium Chicken', 400, 25, 40, 10, 3, 350);
        $highSodiumMenu = $this->createMenu('High Sodium Chicken', 400, 25, 40, 10, 3, 900);
        $unsafeMenu = $this->createMenu('Seafood Rice', 400, 25, 40, 10, 3, 350);
        $unsafeMenu->food->allergens()->attach($seafood->id);

        $goal = app(GoalCalculationService::class)
            ->calculateUserGoal($this->memberA->fresh());

        $this->assertSame('weight_management', $goal['health_goal']['slug']);
        $this->assertSame('disease_and_health_goal_adjusted', $goal['goal_mode']);
        $this->assertSame($goal['base_goal']['energy'] - 500, $goal['goal']['energy']);
        $this->assertSame(1500, $goal['goal']['sodium']);

        $response = $this->actingAs($this->memberA)->getJson('/api/recommendations');
        $response->assertOk();

        $menuIds = array_column($response->json('data'), 'menu_id');
        $this->assertContains($safeMenu->id, $menuIds);
        $this->assertNotContains($highSodiumMenu->id, $menuIds);
        $this->assertNotContains($unsafeMenu->id, $menuIds);
        $response
            ->assertJsonPath('data.0.filter_basis.0', 'diseases')
            ->assertJsonPath('data.0.filter_basis.1', 'allergies')
            ->assertJsonPath('data.0.matched_conditions.0', 'hypertension');

        $reasons = implode(' ', $response->json('data.0.reasons'));
        $this->assertStringContainsString('โรคความดันโลหิตสูง', $reasons);
        $this->assertStringContainsString('แพ้อาหาร', $reasons);
        $this->assertStringNotContainsString('ควบคุมน้ำหนัก', $reasons);
    }

    public function test_every_flutter_health_goal_maps_to_authoritative_nutrition_targets(): void
    {
        $service = app(GoalCalculationService::class);

        $cases = [
            'เพื่อสุขภาพที่ดี' => 'general_health',
            'ลดน้ำหนัก' => 'weight_management',
            'เพิ่มน้ำหนัก' => 'weight_gain',
            'สร้างกล้ามเนื้อ' => 'muscle_gain',
        ];

        foreach ($cases as $label => $expectedSlug) {
            $this->memberB->healthProfile->update([
                'notes' => json_encode(['health_goal' => $label], JSON_UNESCAPED_UNICODE),
            ]);

            $result = $service->calculateUserGoal($this->memberB->fresh());
            $this->assertSame($expectedSlug, $result['health_goal']['slug']);

            if ($expectedSlug === 'weight_management') {
                $this->assertSame($result['base_goal']['energy'] - 500, $result['goal']['energy']);
            } elseif ($expectedSlug === 'weight_gain') {
                $this->assertSame($result['base_goal']['energy'] + 300, $result['goal']['energy']);
            } elseif ($expectedSlug === 'muscle_gain') {
                $this->assertSame($result['base_goal']['energy'] + 300, $result['goal']['energy']);
                $this->assertGreaterThanOrEqual((int) round(55 * 1.6), $result['goal']['protein']);
            }
        }
    }

    public function test_legacy_health_goal_labels_remain_backward_compatible(): void
    {
        $service = app(GoalCalculationService::class);

        $cases = [
            'ควบคุมน้ำหนัก/ลดน้ำหนัก' => 'weight_management',
            'ควบคุมน้ำตาล/เบาหวาน' => 'blood_sugar_control',
            'ลดโซเดียม/โรคไต/ความดัน' => 'sodium_control',
        ];

        foreach ($cases as $label => $expectedSlug) {
            $this->memberB->healthProfile->update([
                'notes' => json_encode(['health_goal' => $label], JSON_UNESCAPED_UNICODE),
            ]);

            $result = $service->calculateUserGoal($this->memberB->fresh());
            $this->assertSame($expectedSlug, $result['health_goal']['slug']);
        }
    }

    public function test_account_switching_does_not_leak_disease_filter_state(): void
    {
        $hypertension = Disease::query()->create([
            'name' => 'โรคความดันโลหิตสูง',
            'slug' => 'hypertension',
        ]);
        $this->memberA->diseases()->attach($hypertension->id);
        $menu = $this->createMenu('High Sodium Menu', 400, 20, 40, 10, 4, 700);

        $resA = $this->actingAs($this->memberA)->getJson('/api/recommendations');
        $resB = $this->actingAs($this->memberB)->getJson('/api/recommendations');

        $this->assertNotContains($menu->id, array_column($resA->json('data'), 'menu_id'));
        $this->assertContains($menu->id, array_column($resB->json('data'), 'menu_id'));
    }
}
