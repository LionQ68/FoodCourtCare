<?php

namespace Tests\Feature;

use App\Models\Food;
use App\Models\KitchenTicket;
use App\Models\Order;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\KitchenService;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class KitchenQueueTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    private User $vendorUser;

    private User $member;

    private Vendor $vendor;

    private Vendor $anotherVendor;

    private VendorMenu $menuItem1;

    private VendorMenu $menuItem2;

    private VendorMenu $menuItemAnotherVendor;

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
            'name' => 'My Shop',
            'slug' => 'my-shop',
            'is_active' => true,
        ]);

        $this->anotherVendor = Vendor::query()->create([
            'user_id' => null,
            'name' => 'Another Shop',
            'slug' => 'another-shop',
            'is_active' => true,
        ]);

        $food1 = Food::query()->create(['name' => 'Pad Thai', 'slug' => 'pad-thai', 'is_active' => true]);
        $food2 = Food::query()->create(['name' => 'Fried Rice', 'slug' => 'fried-rice', 'is_active' => true]);
        $food3 = Food::query()->create(['name' => 'Green Curry', 'slug' => 'green-curry', 'is_active' => true]);

        $this->menuItem1 = VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food1->id,
            'price' => 80.00,
            'cook_time_minutes' => 12,
            'is_available' => true,
        ]);

        $this->menuItem2 = VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food2->id,
            'price' => 70.00,
            'cook_time_minutes' => 8,
            'is_available' => true,
        ]);

        $this->menuItemAnotherVendor = VendorMenu::query()->create([
            'vendor_id' => $this->anotherVendor->id,
            'food_id' => $food3->id,
            'price' => 120.00,
            'cook_time_minutes' => 15,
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
     * Test kitchen queue generation when an order becomes paid.
     */
    public function test_kitchen_queue_generation_on_payment()
    {
        $order = $this->createTestOrder();

        $order->items()->create([
            'vendor_menu_id' => $this->menuItem1->id,
            'quantity' => 1,
            'unit_price' => 80.00,
            'total_price' => 80.00,
        ]);

        $response = $this->actingAs($this->member)
            ->postJson('/api/payments', [
                'order_id' => $order->id,
                'method' => 'qr_code',
                'transaction_reference' => 'TXN-999',
            ]);

        $response->assertStatus(201);

        $order->refresh();
        $this->assertEquals('paid', $order->status);

        $tickets = KitchenTicket::query()->where('order_id', $order->id)->get();
        $this->assertCount(1, $tickets);

        $ticket = $tickets->first();
        $this->assertEquals($this->vendor->id, $ticket->vendor_id);
        $this->assertEquals('pending', $ticket->status);
        $this->assertSame(
            (string) $order->queue()->value('queue_number'),
            (string) $ticket->queue_number
        );
        $this->assertEquals(12, $ticket->estimated_minutes);
    }

    /**
     * Test daily queue number resets and increases sequentially.
     */
    public function test_queue_ordering_sequential_and_resets_daily()
    {
        $order1 = $this->createTestOrder();
        $t1 = KitchenTicket::query()->create([
            'order_id' => $order1->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'pending',
        ]);

        $service = app(KitchenService::class);

        $q2 = $service->assignQueueNumber($this->vendor->id);
        $this->assertEquals('A002', $q2);

        Carbon::setTestNow(Carbon::now()->subDay());
        $order2 = $this->createTestOrder();
        $yesterdayTicket = KitchenTicket::query()->create([
            'order_id' => $order2->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'pending',
            'created_at' => Carbon::now(),
        ]);
        Carbon::setTestNow();

        $q3 = $service->assignQueueNumber($this->vendor->id);
        $this->assertEquals('A002', $q3);
    }

    public function test_customer_order_and_vendor_kds_use_the_same_canonical_queue_number(): void
    {
        $order = $this->createTestOrder();
        $order->items()->create([
            'vendor_menu_id' => $this->menuItem1->id,
            'quantity' => 1,
            'unit_price' => 80,
            'total_price' => 80,
        ]);
        $order->queue()->create([
            'vendor_id' => $this->vendor->id,
            'queue_number' => 27,
            'status' => 'waiting',
            'estimated_wait_minutes' => 7,
        ]);

        $ticket = app(KitchenService::class)->createTicketsFromOrder($order)[0];

        $this->assertSame('27', (string) $ticket->queue_number);
        $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/kitchen')
            ->assertOk()
            ->assertJsonPath('data.0.queue_number', 27)
            ->assertJsonPath('data.0.queue_display', 'Q-027');
    }

    /**
     * Test strict status transitions validation rules.
     */
    public function test_status_transitions()
    {
        $order = $this->createTestOrder();
        $ticket = KitchenTicket::query()->create([
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'pending',
        ]);

        $service = app(KitchenService::class);

        $this->expectException(\InvalidArgumentException::class);
        $service->startCooking($ticket->id);
    }

    public function test_valid_status_transitions_flow()
    {
        $order = $this->createTestOrder();
        $ticket = KitchenTicket::query()->create([
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'pending',
        ]);

        $service = app(KitchenService::class);

        $ticket = $service->acceptTicket($ticket->id);
        $this->assertEquals('accepted', $ticket->status);

        $ticket = $service->startCooking($ticket->id);
        $this->assertEquals('cooking', $ticket->status);
        $this->assertNotNull($ticket->started_at);

        $ticket = $service->markReady($ticket->id);
        $this->assertEquals('ready', $ticket->status);
        $this->assertNotNull($ticket->finished_at);

        $ticket = $service->markServed($ticket->id);
        $this->assertEquals('served', $ticket->status);
        $this->assertNotNull($ticket->served_at);
    }

    public function test_cancellation_limits()
    {
        $order = $this->createTestOrder();
        $ticket = KitchenTicket::query()->create([
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'cooking',
        ]);

        $service = app(KitchenService::class);

        $this->expectException(\InvalidArgumentException::class);
        $service->cancelTicket($ticket->id);
    }

    /**
     * Test that order items belonging to multiple vendors generate split tickets.
     */
    public function test_vendor_separation_split_tickets()
    {
        $order = Order::query()->create([
            'user_id' => $this->member->id,
            'vendor_id' => $this->vendor->id,
            'order_number' => 'ORD-002',
            'status' => 'pending',
            'total' => 200.00,
        ]);

        $order->items()->create([
            'vendor_menu_id' => $this->menuItem1->id,
            'quantity' => 1,
            'unit_price' => 80.00,
            'total_price' => 80.00,
        ]);

        $order->items()->create([
            'vendor_menu_id' => $this->menuItemAnotherVendor->id,
            'quantity' => 1,
            'unit_price' => 120.00,
            'total_price' => 120.00,
        ]);

        $service = app(KitchenService::class);
        $tickets = $service->createTicketsFromOrder($order);

        $this->assertCount(2, $tickets);

        $vendorIds = collect($tickets)->pluck('vendor_id')->all();
        $this->assertContains($this->vendor->id, $vendorIds);
        $this->assertContains($this->anotherVendor->id, $vendorIds);
    }

    /**
     * Test unauthorized access protection.
     */
    public function test_unauthorized_access()
    {
        $order = $this->createTestOrder();
        $ticket = KitchenTicket::query()->create([
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'pending',
        ]);

        $response = $this->actingAs($this->member)
            ->patchJson("/api/admin/kitchen/tickets/{$ticket->id}/accept");

        $response->assertStatus(403);

        $anotherVendorUser = User::query()->create([
            'role_id' => Role::query()->where('slug', 'vendor')->first()->id,
            'name' => 'Another Vendor User',
            'email' => 'another_vendor@test.com',
            'password' => bcrypt('password'),
        ]);

        $response = $this->actingAs($anotherVendorUser)
            ->getJson('/api/vendor/kitchen');

        $response->assertStatus(403);
    }

    public function test_vendor_kds_hides_previous_day_served_tickets_but_keeps_history_and_unfinished_work(): void
    {
        Carbon::setTestNow('2026-09-16 08:00:00');

        $todayOrder = $this->createTestOrder();
        $todayServed = KitchenTicket::query()->create([
            'order_id' => $todayOrder->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'served',
            'served_at' => now(),
        ]);

        $oldOrder = $this->createTestOrder();
        $oldServed = KitchenTicket::query()->create([
            'order_id' => $oldOrder->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A002',
            'status' => 'served',
            'served_at' => now()->subDay(),
        ]);

        $unfinishedOrder = $this->createTestOrder();
        $unfinished = KitchenTicket::query()->create([
            'order_id' => $unfinishedOrder->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A003',
            'status' => 'cooking',
            'created_at' => now()->subDay(),
        ]);

        $kdsIds = collect($this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/kitchen')
            ->assertOk()
            ->json('data'))->pluck('id');

        $this->assertTrue($kdsIds->contains($todayServed->id));
        $this->assertFalse($kdsIds->contains($oldServed->id));
        $this->assertTrue($kdsIds->contains($unfinished->id));

        $historyIds = collect($this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/kitchen/history')
            ->assertOk()
            ->json('data'))->pluck('id');
        $this->assertTrue($historyIds->contains($oldServed->id));

        Carbon::setTestNow();
    }
}
