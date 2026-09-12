<?php

namespace Tests\Feature;

use App\Models\HealthProfile;
use App\Models\Allergen;
use App\Models\Disease;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Role;
use App\Models\User;
use App\Models\VendorMenu;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class NutritionDashboardTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private ?int $vendorMenuId = null;

    protected function setUp(): void
    {
        parent::setUp();

        $role = Role::create(['name' => 'customer', 'slug' => 'customer']);
        $this->user = User::factory()->create(['role_id' => $role->id]);

        HealthProfile::create([
            'user_id' => $this->user->id,
            'age' => 25,
            'weight' => 50,
            'height' => 160,
            'bmi' => 19.5,
            'gender' => 'female',
            'activity_level' => 'moderately_active',
        ]);
    }

    public function test_guest_cannot_access_nutrition_dashboard()
    {
        $response = $this->getJson('/api/dashboard/nutrition');
        $response->assertStatus(401);
    }

    public function test_authenticated_user_can_access_nutrition_dashboard_and_receive_valid_goals()
    {
        $response = $this->actingAs($this->user)
            ->getJson('/api/dashboard/nutrition');

        $response->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonStructure([
                'today' => ['energy', 'protein', 'carbohydrate', 'fat', 'sugar', 'sodium'],
                'goal' => ['energy', 'protein', 'carbohydrate', 'fat', 'sugar', 'sodium'],
                'remaining' => ['energy', 'protein', 'carbohydrate', 'fat', 'sugar', 'sodium'],
                'water' => ['current', 'goal'],
                'nutrition_score',
                'recommendations',
                'meals',
                'demographics' => ['age', 'gender', 'height', 'weight', 'bmi', 'activity_level'],
                'profile_context' => [
                    'is_complete',
                    'health_goal' => ['slug', 'label'],
                    'diseases',
                    'allergies',
                    'applied_conditions',
                    'goal_mode',
                ],
                'history_period_days',
                'nutrition_history',
                'history_summary' => [
                    'total_days',
                    'days_with_orders',
                    'analyzable_days',
                    'coverage_percent',
                    'complete_items',
                    'total_items',
                    'complete_item_percent',
                    'average',
                    'days_above_goal',
                ],
                'health_insights',
                'risk_assessment' => [
                    'status',
                    'title',
                    'message',
                    'minimum_analyzable_days',
                ],
            ]);

        // Females (Mifflin-St Jeor): BMR = (10 * 50) + (6.25 * 160) - (5 * 25) - 161 = 1214
        // TDEE = 1214 * 1.55 = 1881.7 => 1882
        $response->assertJsonPath('goal.energy', 1882);
        $response->assertJsonPath('demographics.gender', 'female');
        $response->assertJsonPath('demographics.activity_level', 'moderately_active');
        $response->assertJsonPath('profile_context.is_complete', true);
        $response->assertJsonPath('profile_context.health_goal.slug', 'general_health');
        $response->assertJsonPath('history_period_days', 7);
        $response->assertJsonPath('risk_assessment.status', 'insufficient_history');

        foreach ($response->json('recommendations') as $recommendation) {
            $this->assertStringNotContainsString('ดื่มน้ำ', $recommendation);
            $this->assertStringNotContainsString('ความชุ่มชื้น', $recommendation);
        }
    }

    public function test_dashboard_explains_health_goal_disease_and_allergy_context(): void
    {
        $disease = Disease::create([
            'name' => 'โรคเบาหวาน (Diabetes)',
            'slug' => 'diabetes',
        ]);
        $allergen = Allergen::create([
            'name' => 'กุ้ง (Shrimp)',
            'slug' => 'shrimp',
        ]);

        $this->user->healthProfile->update([
            'notes' => json_encode(['health_goal' => 'สร้างกล้ามเนื้อ'], JSON_UNESCAPED_UNICODE),
        ]);
        $this->user->diseases()->attach($disease->id);
        $this->user->allergens()->attach($allergen->id);

        $response = $this->actingAs($this->user)
            ->getJson('/api/dashboard/nutrition');

        $response->assertOk()
            ->assertJsonPath('goal.energy', 2182)
            ->assertJsonPath('goal.carbohydrate', 200)
            ->assertJsonPath('goal.sugar', 24)
            ->assertJsonPath('profile_context.health_goal.slug', 'muscle_gain')
            ->assertJsonPath('profile_context.health_goal.label', 'สร้างกล้ามเนื้อ')
            ->assertJsonPath('profile_context.goal_mode', 'disease_and_health_goal_adjusted')
            ->assertJsonPath('profile_context.diseases.0.slug', 'diabetes')
            ->assertJsonPath('profile_context.allergies.0.slug', 'shrimp')
            ->assertJsonPath('profile_context.applied_conditions.0.slug', 'diabetes');
    }

    public function test_dashboard_marks_missing_health_profile_as_incomplete(): void
    {
        $this->user->healthProfile->delete();
        $this->user->unsetRelation('healthProfile');

        $response = $this->actingAs($this->user)
            ->getJson('/api/dashboard/nutrition');

        $response->assertOk()
            ->assertJsonPath('profile_context.is_complete', false);
    }

    public function test_user_can_increment_water_intake()
    {
        $response = $this->actingAs($this->user)
            ->postJson('/api/dashboard/nutrition/water');

        $response->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonPath('water.current', 1);

        $response = $this->actingAs($this->user)
            ->postJson('/api/dashboard/nutrition/water');

        $response->assertStatus(200)
            ->assertJsonPath('water.current', 2);
    }

    public function test_history_uses_order_snapshots_and_quantity_without_rewriting_history(): void
    {
        $this->createCompletedOrderWithSnapshot(now()->subDays(2), 2, [
            'calories' => 400,
            'protein' => 20,
            'carbs' => 50,
            'fat' => 10,
            'sugar' => 5,
            'sodium' => 600,
        ]);
        $this->createCompletedOrderWithSnapshot(now()->subDay(), 1, [
            'calories' => 600,
            'protein' => 40,
            'carbs' => 70,
            'fat' => 20,
            'sugar' => 15,
            'sodium' => 1000,
        ]);

        $response = $this->actingAs($this->user)
            ->getJson('/api/dashboard/nutrition?days=7');

        $response->assertOk()
            ->assertJsonPath('history_summary.analyzable_days', 2)
            ->assertJsonPath('history_summary.complete_items', 2)
            ->assertJsonPath('history_summary.total_items', 2)
            ->assertJsonPath('history_summary.average.energy', 700)
            ->assertJsonPath('history_summary.average.protein', 40)
            ->assertJsonPath('history_summary.average.carbohydrate', 85)
            ->assertJsonPath('history_summary.average.sodium', 1100);

        $historyDay = collect($response->json('nutrition_history'))
            ->firstWhere('date', now()->subDays(2)->toDateString());
        $this->assertCount(1, $historyDay['items']);
        $this->assertTrue($historyDay['items'][0]['nutrition_complete']);
        $this->assertSame(2, $historyDay['items'][0]['quantity']);
        $this->assertSame(800, $historyDay['items'][0]['nutrition']['energy']);
        $this->assertEquals(40.0, $historyDay['items'][0]['nutrition']['protein']);
        $this->assertNotEmpty($historyDay['items'][0]['name']);
    }

    public function test_day_with_missing_snapshot_is_reported_and_excluded_from_average(): void
    {
        $order = Order::factory()->create([
            'user_id' => $this->user->id,
            'status' => 'completed',
            'completed_at' => now()->subDay(),
        ]);
        OrderItem::factory()->create([
            'order_id' => $order->id,
            'vendor_menu_id' => $this->vendorMenuId(),
            'quantity' => 1,
            'nutrition_snapshot' => [
                'calories' => 500,
                'protein' => 25,
                'carbs' => 60,
                'fat' => 15,
                'sugar' => 8,
                'sodium' => 700,
            ],
        ]);
        OrderItem::factory()->create([
            'order_id' => $order->id,
            'vendor_menu_id' => $this->vendorMenuId(),
            'quantity' => 1,
            'nutrition_snapshot' => null,
        ]);

        $response = $this->actingAs($this->user)
            ->getJson('/api/dashboard/nutrition?days=7');

        $response->assertOk()
            ->assertJsonPath('history_summary.days_with_orders', 1)
            ->assertJsonPath('history_summary.analyzable_days', 0)
            ->assertJsonPath('history_summary.complete_items', 1)
            ->assertJsonPath('history_summary.total_items', 2)
            ->assertJsonPath('history_summary.complete_item_percent', 50)
            ->assertJsonPath('history_summary.average.energy', 0);
    }

    public function test_history_period_is_restricted_to_supported_values(): void
    {
        $this->actingAs($this->user)
            ->getJson('/api/dashboard/nutrition?days=14')
            ->assertOk()
            ->assertJsonPath('history_period_days', 14)
            ->assertJsonCount(14, 'nutrition_history');

        $this->actingAs($this->user)
            ->getJson('/api/dashboard/nutrition?days=30')
            ->assertUnprocessable();
    }

    public function test_health_insights_require_seven_analyzable_days_and_are_not_a_disease_risk_score(): void
    {
        $disease = Disease::create([
            'name' => 'โรคเบาหวาน (Diabetes)',
            'slug' => 'diabetes',
        ]);
        $this->user->diseases()->attach($disease->id);

        foreach (range(0, 6) as $daysAgo) {
            $this->createCompletedOrderWithSnapshot(now()->subDays($daysAgo), 1, [
                'calories' => 1500,
                'protein' => 70,
                'carbs' => 180,
                'fat' => 50,
                'sugar' => 30,
                'sodium' => 1800,
            ]);
        }

        $response = $this->actingAs($this->user)
            ->getJson('/api/dashboard/nutrition?days=7');

        $response->assertOk()
            ->assertJsonPath('risk_assessment.status', 'diet_pattern_ready')
            ->assertJsonPath('health_insights.0.metric', 'sugar')
            ->assertJsonPath('health_insights.0.days_above_goal', 7);

        $this->assertStringNotContainsString(
            'เปอร์เซ็นต์ความเสี่ยง',
            (string) $response->json('health_insights.0.message')
        );
    }

    private function createCompletedOrderWithSnapshot(
        \DateTimeInterface $completedAt,
        int $quantity,
        array $snapshot
    ): Order {
        $order = Order::factory()->create([
            'user_id' => $this->user->id,
            'status' => 'completed',
            'completed_at' => $completedAt,
        ]);
        OrderItem::factory()->create([
            'order_id' => $order->id,
            'vendor_menu_id' => $this->vendorMenuId(),
            'quantity' => $quantity,
            'nutrition_snapshot' => $snapshot,
        ]);

        return $order;
    }

    private function vendorMenuId(): int
    {
        return $this->vendorMenuId ??= VendorMenu::factory()->create()->id;
    }
}
