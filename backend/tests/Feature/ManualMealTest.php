<?php

namespace Tests\Feature;

use App\Models\FoodVersion;
use App\Models\ManualMeal;
use App\Models\Nutrition;
use App\Models\Order;
use App\Models\User;
use App\Models\VendorMenu;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class ManualMealTest extends TestCase
{
    use RefreshDatabase;

    private function menu(): VendorMenu
    {
        $menu = VendorMenu::factory()->create(['approval_status' => 'approved', 'is_available' => false]);
        $nutrition = Nutrition::create(['calories' => 400, 'protein' => 20, 'carbs' => 50, 'fat' => 10, 'sugar' => 4, 'sodium' => 600]);
        FoodVersion::create(['food_id' => $menu->food_id, 'nutrition_id' => $nutrition->id, 'version' => 1, 'is_active' => true, 'effective_at' => now()]);

        return $menu;
    }

    private function payload(VendorMenu $menu): array
    {
        return ['menu_id' => $menu->id, 'request_key' => (string) Str::uuid(), 'eaten_on' => today()->toDateString(),
            'meal_type' => 'Lunch', 'quantity' => 1.5, 'note' => 'ร้านนอกระบบ'];
    }

    public function test_snapshot_fractional_totals_idempotency_and_no_order_created(): void
    {
        $user = User::factory()->create();
        $menu = $this->menu();
        $menu->update(['image' => 'media/menus/history-test.jpg']);
        $payload = $this->payload($menu);
        $this->actingAs($user)->getJson('/api/dashboard/manual-meals/menus')
            ->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.vendor_name', $menu->vendor->name);
        $id = $this->postJson('/api/dashboard/manual-meals', $payload)->assertCreated()->json('data.id');
        $this->postJson('/api/dashboard/manual-meals', $payload)->assertOk()->assertJsonPath('data.id', $id);
        $this->assertDatabaseCount('manual_meals', 1);
        $this->assertSame(0, Order::count());
        $menu->food->nutrition->update(['calories' => 900]);
        $response = $this->getJson('/api/dashboard/nutrition?days=14')->assertOk();
        $this->assertEquals(600, $response->json('today.energy'));
        $this->assertEquals(30, $response->json('today.protein'));
        $this->assertEquals(75, $response->json('today.carbohydrate'));
        $this->assertEquals(15, $response->json('today.fat'));
        $this->assertEquals(6, $response->json('today.sugar'));
        $this->assertEquals(900, $response->json('today.sodium'));
        $days = collect($response->json('nutrition_history'));
        $this->assertEquals(600, $days->last()['values']['energy']);
        $this->assertEquals(1.5, $days->last()['items'][0]['quantity']);
        $this->assertEquals(600, $response->json('history_summary.average.energy'));
        $this->assertSame('manual', $response->json('meals.0.source'));
        $this->assertSame($menu->vendor->name, $response->json('nutrition_history.13.items.0.vendor_name'));
        $this->assertStringContainsString('history-test.jpg', $response->json('nutrition_history.13.items.0.image_url'));
    }

    public function test_edit_delete_dates_and_ownership(): void
    {
        $user = User::factory()->create();
        $other = User::factory()->create();
        $payload = $this->payload($this->menu());
        $id = $this->actingAs($user)->postJson('/api/dashboard/manual-meals', $payload)->assertCreated()->json('data.id');
        $this->actingAs($other)->putJson('/api/dashboard/manual-meals/'.$id, $payload)->assertNotFound();
        $this->deleteJson('/api/dashboard/manual-meals/'.$id)->assertNotFound();
        $this->getJson('/api/dashboard/manual-meals?date='.today()->toDateString())->assertJsonCount(0, 'data');
        $payload['quantity'] = 0.5;
        $payload['eaten_on'] = today()->subDay()->toDateString();
        $this->actingAs($user)->putJson('/api/dashboard/manual-meals/'.$id, $payload)->assertOk();
        $dashboard = $this->getJson('/api/dashboard/nutrition?days=7')->assertOk();
        $this->assertEquals(0, $dashboard->json('today.energy'));
        $day = collect($dashboard->json('nutrition_history'))->firstWhere('date', $payload['eaten_on']);
        $this->assertEquals(200, $day['values']['energy']);
        $this->deleteJson('/api/dashboard/manual-meals/'.$id)->assertNoContent();
        $this->assertSame(0, ManualMeal::count());
    }

    public function test_only_approved_complete_nutrition_is_selectable_and_values_are_validated(): void
    {
        $user = User::factory()->create();
        $menu = $this->menu();
        $payload = $this->payload($menu);
        $this->actingAs($user)->postJson('/api/dashboard/manual-meals', [...$payload, 'quantity' => -1])->assertUnprocessable();
        $this->postJson('/api/dashboard/manual-meals', [...$payload, 'eaten_on' => today()->addDay()->toDateString()])->assertUnprocessable();
        $menu->update(['approval_status' => 'pending']);
        $this->postJson('/api/dashboard/manual-meals', $payload)->assertNotFound();
        $this->getJson('/api/dashboard/manual-meals/menus')->assertJsonCount(0, 'data');
        $menu->update(['approval_status' => 'approved']);
        $menu->food->versions()->update(['is_active' => false]);
        $this->postJson('/api/dashboard/manual-meals', $payload)->assertUnprocessable();
        $this->assertDatabaseCount('manual_meals', 0);
    }

    public function test_menu_search_tolerates_typos_and_ranks_the_closest_name_first(): void
    {
        $user = User::factory()->create();
        $closest = $this->menu();
        $closest->food->update(['name' => 'ข้าวกะเพราหมูสับ']);
        $other = $this->menu();
        $other->food->update(['name' => 'ข้าวผัดหมู']);

        $response = $this->actingAs($user)
            ->getJson('/api/dashboard/manual-meals/menus?q='.urlencode('ข้าวกะเพาหมูสับ'))
            ->assertOk();

        $response->assertJsonPath('data.0.id', $closest->id)
            ->assertJsonPath('data.0.name', 'ข้าวกะเพราหมูสับ');
        $this->assertGreaterThan(0.7, (float) $response->json('data.0.match_score'));
    }
}
