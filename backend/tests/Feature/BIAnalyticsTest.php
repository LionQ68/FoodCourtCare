<?php

namespace Tests\Feature;

use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\InventoryItem;
use App\Models\KitchenTicket;
use App\Models\MeasurementUnit;
use App\Models\Order;
use App\Models\Payment;
use App\Models\Review;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\Warehouse;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class BIAnalyticsTest extends TestCase
{
    use RefreshDatabase;

    protected User $admin;

    protected User $vendorOwner;

    protected User $member;

    protected function setUp(): void
    {
        parent::setUp();

        // Create roles
        $adminRole = Role::create(['name' => 'admin', 'slug' => 'admin']);
        $vendorRole = Role::create(['name' => 'vendor', 'slug' => 'vendor']);
        $memberRole = Role::create(['name' => 'member', 'slug' => 'member']);

        // Create users
        $this->admin = User::factory()->create(['role_id' => $adminRole->id]);
        $this->vendorOwner = User::factory()->create(['role_id' => $vendorRole->id]);
        $this->member = User::factory()->create(['role_id' => $memberRole->id]);

        // Create vendor
        $vendor = Vendor::create([
            'user_id' => $this->vendorOwner->id,
            'name' => 'Test Vendor',
            'slug' => 'test-vendor',
            'shop_name' => 'Test Vendor Stall',
            'is_active' => true,
        ]);

        // Create order & payment
        $order = Order::create([
            'user_id' => $this->member->id,
            'vendor_id' => $vendor->id,
            'order_number' => 'ORD-123456',
            'status' => 'completed',
            'subtotal' => 200.00,
            'tax' => 14.00,
            'total' => 214.00,
        ]);

        Payment::create([
            'order_id' => $order->id,
            'provider' => 'promptpay',
            'provider_reference' => 'TXN-123456',
            'payment_method' => 'promptpay',
            'status' => 'paid',
            'amount' => 214.00,
        ]);

        // Create ticket
        KitchenTicket::create([
            'order_id' => $order->id,
            'vendor_id' => $vendor->id,
            'queue_number' => 1,
            'status' => 'served',
            'started_at' => now()->subMinutes(10),
            'finished_at' => now(),
        ]);

        // Create review
        Review::create([
            'user_id' => $this->member->id,
            'vendor_id' => $vendor->id,
            'rating' => 5,
            'comment' => 'Very delicious!',
        ]);

        // Create warehouse
        $warehouse = Warehouse::create([
            'name' => 'Main Warehouse',
            'code' => 'WH01',
            'is_active' => true,
        ]);

        // Create ingredient
        $unit = MeasurementUnit::create(['name' => 'kg', 'slug' => 'kg', 'symbol' => 'kg']);
        $cat = IngredientCategory::create(['name' => 'Veg', 'slug' => 'veg']);
        $ing = Ingredient::create([
            'name' => 'Rice',
            'category_id' => $cat->id,
            'base_unit' => 'kg',
            'weight_per_unit' => 1.0,
            'cost_per_unit' => 15.00,
            'is_active' => true,
        ]);

        InventoryItem::create([
            'warehouse_id' => $warehouse->id,
            'ingredient_id' => $ing->id,
            'quantity' => 25.00,
            'available_quantity' => 25.00,
        ]);
    }

    public function test_authenticated_user_can_access_dashboard()
    {
        $response = $this->actingAs($this->admin, 'sanctum')
            ->getJson('/api/analytics/dashboard');

        $response->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonStructure(['success', 'data' => ['total_revenue', 'today_revenue', 'orders_today']]);
    }

    public function test_authenticated_user_can_access_sales_analytics()
    {
        $response = $this->actingAs($this->admin, 'sanctum')
            ->getJson('/api/analytics/sales');

        $response->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonStructure(['success', 'data' => ['gross_revenue', 'net_revenue', 'vat']]);
    }

    public function test_authenticated_user_can_access_vendor_analytics()
    {
        $response = $this->actingAs($this->admin, 'sanctum')
            ->getJson('/api/analytics/vendors?vendor_id=1');

        $response->assertStatus(200)
            ->assertJsonPath('success', true);
    }

    public function test_unauthenticated_user_cannot_access_analytics()
    {
        $response = $this->getJson('/api/analytics/dashboard');

        $response->assertStatus(401);
    }
}
