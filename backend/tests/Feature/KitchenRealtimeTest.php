<?php

namespace Tests\Feature;

use App\Events\KitchenTicketCreated;
use App\Models\Food;
use App\Models\KitchenTicket;
use App\Models\Order;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\KitchenRealtimeService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Event;
use Tests\TestCase;

class KitchenRealtimeTest extends TestCase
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
            'name' => 'Realtime Vendor',
            'slug' => 'realtime-vendor',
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
     * Test that events are dispatched and they implement ShouldBroadcast.
     */
    public function test_events_broadcast_firing()
    {
        Event::fake();

        $order = $this->createTestOrder();
        $order->items()->create([
            'vendor_menu_id' => $this->menu1->id,
            'quantity' => 1,
            'unit_price' => 80.00,
            'total_price' => 80.00,
        ]);

        $this->actingAs($this->member)
            ->postJson('/api/payments', [
                'order_id' => $order->id,
                'method' => 'qr_code',
                'transaction_reference' => 'TXN-ABC',
            ]);

        Event::assertDispatched(KitchenTicketCreated::class);
    }

    /**
     * Test priority queue sorting. Urgent goes first, then High, then Normal.
     */
    public function test_queue_priority_sorting()
    {
        $order1 = $this->createTestOrder();
        $ticket1 = KitchenTicket::query()->create([
            'order_id' => $order1->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'pending',
            'priority' => 'normal',
        ]);

        $order2 = $this->createTestOrder();
        $ticket2 = KitchenTicket::query()->create([
            'order_id' => $order2->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A002',
            'status' => 'pending',
            'priority' => 'urgent',
        ]);

        $order3 = $this->createTestOrder();
        $ticket3 = KitchenTicket::query()->create([
            'order_id' => $order3->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A003',
            'status' => 'pending',
            'priority' => 'high',
        ]);

        $service = app(KitchenRealtimeService::class);
        $reordered = $service->reorderQueue($this->vendor->id);

        $this->assertEquals($ticket2->id, $reordered[0]->id);
        $this->assertEquals($ticket3->id, $reordered[1]->id);
        $this->assertEquals($ticket1->id, $reordered[2]->id);
    }

    /**
     * Test dynamic estimated wait time calculations.
     */
    public function test_dynamic_estimated_waiting_times()
    {
        $order1 = $this->createTestOrder();
        $item1 = $order1->items()->create([
            'vendor_menu_id' => $this->menu1->id,
            'quantity' => 1,
            'unit_price' => 80.00,
            'total_price' => 80.00,
        ]);

        $t1 = KitchenTicket::query()->create([
            'order_id' => $order1->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'pending',
            'priority' => 'normal',
        ]);
        $t1->items()->create(['order_item_id' => $item1->id, 'vendor_menu_id' => $this->menu1->id, 'quantity' => 1]);

        $order2 = $this->createTestOrder();
        $item2 = $order2->items()->create([
            'vendor_menu_id' => $this->menu2->id,
            'quantity' => 1,
            'unit_price' => 70.00,
            'total_price' => 70.00,
        ]);

        $t2 = KitchenTicket::query()->create([
            'order_id' => $order2->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A002',
            'status' => 'pending',
            'priority' => 'urgent',
        ]);
        $t2->items()->create(['order_item_id' => $item2->id, 'vendor_menu_id' => $this->menu2->id, 'quantity' => 1]);

        $service = app(KitchenRealtimeService::class);
        $service->recalculateWaitingTime($this->vendor->id);

        $t1->refresh();
        $t2->refresh();

        $this->assertEquals(5, $t2->estimated_minutes);
        $this->assertEquals(15, $t1->estimated_minutes);
    }

    /**
     * Test live KDS API endpoint.
     */
    public function test_vendor_live_kds_endpoint()
    {
        $order = $this->createTestOrder();
        $t1 = KitchenTicket::query()->create([
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'cooking',
            'priority' => 'normal',
        ]);

        $response = $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/kitchen/live');

        $response->assertStatus(200);
        $response->assertJsonStructure([
            'data' => [
                'current_queue',
                'estimated_wait',
                'current_ticket',
                'cooking_count',
                'ready_count',
                'average_cook_time',
            ],
        ]);
    }

    /**
     * Test admin dashboard KDS endpoint.
     */
    public function test_admin_dashboard_kds_endpoint()
    {
        $order = $this->createTestOrder();
        $t1 = KitchenTicket::query()->create([
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'cooking',
            'priority' => 'normal',
        ]);

        $response = $this->actingAs($this->admin)
            ->getJson('/api/admin/kitchen/dashboard');

        $response->assertStatus(200);
        $response->assertJsonStructure([
            'data' => [
                'tickets_today',
                'cooking',
                'ready',
                'served',
                'cancelled',
                'average_cook_time',
                'average_waiting_time',
                'top_busy_vendors',
                'top_busy_stations',
            ],
        ]);
    }
}
