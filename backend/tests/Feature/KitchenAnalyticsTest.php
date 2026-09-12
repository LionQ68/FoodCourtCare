<?php

namespace Tests\Feature;

use App\Models\Food;
use App\Models\KitchenMetric;
use App\Models\KitchenTicket;
use App\Models\Order;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\KitchenAnalyticsService;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class KitchenAnalyticsTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    private User $vendorUser;

    private User $member;

    private Vendor $vendor;

    private VendorMenu $menu1;

    private VendorMenu $menu2;

    protected function setUp(): void
    {
        parent::setUp();

        $adminRole = Role::query()->create(['name' => 'Admin', 'slug' => 'admin']);
        $vendorRole = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $memberRole = Role::query()->create(['name' => 'Member', 'slug' => 'member']);

        $this->admin = User::query()->create([
            'role_id' => $adminRole->id,
            'name' => 'Admin User',
            'email' => 'admin@test.com',
            'password' => bcrypt('password'),
        ]);

        $this->vendorUser = User::query()->create([
            'role_id' => $vendorRole->id,
            'name' => 'Vendor User',
            'email' => 'vendor@test.com',
            'password' => bcrypt('password'),
        ]);

        $this->member = User::query()->create([
            'role_id' => $memberRole->id,
            'name' => 'Member User',
            'email' => 'member@test.com',
            'password' => bcrypt('password'),
        ]);

        $this->vendor = Vendor::query()->create([
            'user_id' => $this->vendorUser->id,
            'name' => 'Analytics Vendor',
            'slug' => 'analytics-vendor',
            'is_active' => true,
        ]);

        $food1 = Food::query()->create(['name' => 'Pad Thai', 'slug' => 'pad-thai', 'is_active' => true]);
        $food2 = Food::query()->create(['name' => 'Fried Rice', 'slug' => 'fried-rice', 'is_active' => true]);

        $this->menu1 = VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food1->id,
            'price' => 80.00,
            'cook_time_minutes' => 10,
            'is_available' => true,
        ]);

        $this->menu2 = VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food2->id,
            'price' => 70.00,
            'cook_time_minutes' => 5,
            'is_available' => true,
        ]);
    }

    private function createTestOrder(): Order
    {
        return Order::query()->create([
            'user_id' => $this->member->id,
            'vendor_id' => $this->vendor->id,
            'order_number' => 'ORD-'.uniqid(),
            'status' => 'pending',
            'total' => 150.00,
        ]);
    }

    /**
     * Test daily metrics calculations and database snapshot persistence.
     */
    public function test_daily_metrics_and_snapshot_persistence()
    {
        $order = $this->createTestOrder();
        $ticket = KitchenTicket::query()->create([
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'served',
            'started_at' => Carbon::now()->subMinutes(12),
            'finished_at' => Carbon::now()->subMinutes(2),
            'served_at' => Carbon::now(),
        ]);

        $service = app(KitchenAnalyticsService::class);
        $date = Carbon::today()->toDateString();

        $metrics = $service->calculateDailyMetrics($this->vendor->id, $date);

        $this->assertEquals(1, $metrics['orders_count']);
        $this->assertEquals(1, $metrics['served_count']);
        $this->assertEquals(10, $metrics['average_cook_time']);

        $this->assertDatabaseHas('kitchen_metrics', [
            'vendor_id' => $this->vendor->id,
            'date' => $date,
            'orders_count' => 1,
        ]);
    }

    /**
     * Test Artisan scheduler console command.
     */
    public function test_artisan_metrics_command()
    {
        $order = $this->createTestOrder();
        KitchenTicket::query()->create([
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'served',
            'started_at' => Carbon::now()->subMinutes(12),
            'finished_at' => Carbon::now()->subMinutes(2),
            'served_at' => Carbon::now(),
        ]);

        $exitCode = Artisan::call('kitchen:metrics');
        $this->assertEquals(0, $exitCode);

        $date = Carbon::today()->toDateString();
        $this->assertDatabaseHas('kitchen_metrics', [
            'vendor_id' => $this->vendor->id,
            'date' => $date,
            'orders_count' => 1,
        ]);
    }

    /**
     * Test simple moving average forecasts.
     */
    public function test_simple_moving_average_forecasts()
    {
        $now = Carbon::now();
        $order = $this->createTestOrder();

        $t1 = KitchenTicket::query()->create(['order_id' => $order->id, 'vendor_id' => $this->vendor->id, 'queue_number' => 'A001']);
        DB::table('kitchen_tickets')->where('id', $t1->id)->update(['created_at' => $now->copy()->subHours(1)->startOfHour()->addMinutes(15)]);

        $t2 = KitchenTicket::query()->create(['order_id' => $order->id, 'vendor_id' => $this->vendor->id, 'queue_number' => 'A002']);
        DB::table('kitchen_tickets')->where('id', $t2->id)->update(['created_at' => $now->copy()->subHours(2)->startOfHour()->addMinutes(15)]);

        $t3 = KitchenTicket::query()->create(['order_id' => $order->id, 'vendor_id' => $this->vendor->id, 'queue_number' => 'A003']);
        DB::table('kitchen_tickets')->where('id', $t3->id)->update(['created_at' => $now->copy()->subHours(2)->startOfHour()->addMinutes(30)]);

        $t4 = KitchenTicket::query()->create(['order_id' => $order->id, 'vendor_id' => $this->vendor->id, 'queue_number' => 'A004']);
        DB::table('kitchen_tickets')->where('id', $t4->id)->update(['created_at' => $now->copy()->subHours(3)->startOfHour()->addMinutes(15)]);

        $t5 = KitchenTicket::query()->create(['order_id' => $order->id, 'vendor_id' => $this->vendor->id, 'queue_number' => 'A005']);
        DB::table('kitchen_tickets')->where('id', $t5->id)->update(['created_at' => $now->copy()->subHours(3)->startOfHour()->addMinutes(30)]);

        $t6 = KitchenTicket::query()->create(['order_id' => $order->id, 'vendor_id' => $this->vendor->id, 'queue_number' => 'A006']);
        DB::table('kitchen_tickets')->where('id', $t6->id)->update(['created_at' => $now->copy()->subHours(3)->startOfHour()->addMinutes(45)]);

        $service = app(KitchenAnalyticsService::class);
        $forecast = $service->getForecast($this->vendor->id);

        $this->assertEquals(2.0, $forecast['next_hour_tickets']);
    }

    /**
     * Test global KDS leaderboards.
     */
    public function test_global_leaderboards()
    {
        $order = $this->createTestOrder();
        KitchenTicket::query()->create([
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'served',
            'started_at' => Carbon::now()->subMinutes(12),
            'finished_at' => Carbon::now()->subMinutes(2),
            'served_at' => Carbon::now(),
        ]);

        $service = app(KitchenAnalyticsService::class);
        $leaderboard = $service->getLeaderboards();

        $this->assertArrayHasKey('top_fastest_vendors', $leaderboard);
        $this->assertArrayHasKey('top_busiest_vendors', $leaderboard);
        $this->assertArrayHasKey('top_longest_queue', $leaderboard);
        $this->assertArrayHasKey('top_cooking_stations', $leaderboard);
    }

    /**
     * Test chart trend data generation.
     */
    public function test_trend_data_generation()
    {
        $date = Carbon::today()->toDateString();
        KitchenMetric::query()->create([
            'vendor_id' => $this->vendor->id,
            'date' => $date,
            'orders_count' => 10,
            'served_count' => 8,
            'cancelled_count' => 2,
            'average_wait_time' => 15.00,
            'average_cook_time' => 10.00,
        ]);

        $service = app(KitchenAnalyticsService::class);
        $trends = $service->calculateTrendData($this->vendor->id, 'today');

        $this->assertArrayHasKey('line_chart_ready_data', $trends);
        $this->assertArrayHasKey('bar_chart_ready_data', $trends);
        $this->assertArrayHasKey('pie_chart_ready_data', $trends);
    }

    /**
     * Test the API routes and responses formats.
     */
    public function test_analytics_endpoints_and_authorizations()
    {
        $response = $this->actingAs($this->admin)
            ->getJson('/api/admin/analytics/kitchen');
        $response->assertStatus(200);

        $response = $this->actingAs($this->admin)
            ->getJson('/api/admin/analytics/vendors');
        $response->assertStatus(200);

        $response = $this->actingAs($this->admin)
            ->getJson('/api/admin/analytics/stations');
        $response->assertStatus(200);

        $response = $this->actingAs($this->admin)
            ->getJson('/api/admin/analytics/hourly');
        $response->assertStatus(200);

        $response = $this->actingAs($this->admin)
            ->getJson('/api/admin/analytics/trends');
        $response->assertStatus(200);

        $response = $this->actingAs($this->admin)
            ->getJson('/api/admin/analytics/forecast');
        $response->assertStatus(200);

        $response = $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/analytics');
        $response->assertStatus(200);

        $response = $this->actingAs($this->member)
            ->getJson('/api/admin/analytics/kitchen');
        $response->assertStatus(403);
    }
}
