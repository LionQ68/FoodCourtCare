<?php

namespace Tests\Feature;

use App\Models\Food;
use App\Models\KitchenTicket;
use App\Models\Order;
use App\Models\OrderEvent;
use App\Models\OrderItem;
use App\Models\OrderNotification;
use App\Models\OrderStatusHistory;
use App\Models\Recipe;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\CartService;
use App\Services\CheckoutService;
use App\Services\OrderFulfillmentService;
use App\Services\PaymentService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Validation\ValidationException;
use Tests\TestCase;

class OrderFulfillmentTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private User $vendorUser;

    private User $adminUser;

    private Vendor $vendor;

    private VendorMenu $menu;

    private OrderFulfillmentService $fulfillmentService;

    protected function setUp(): void
    {
        parent::setUp();

        $memberRole = Role::query()->create(['name' => 'Member', 'slug' => 'member']);
        $vendorRole = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $adminRole = Role::query()->create(['name' => 'Admin', 'slug' => 'admin']);

        $this->user = User::factory()->create(['role_id' => $memberRole->id]);
        $this->vendorUser = User::factory()->create(['role_id' => $vendorRole->id]);
        $this->adminUser = User::factory()->create(['role_id' => $adminRole->id]);

        $this->vendor = Vendor::query()->create([
            'user_id' => $this->vendorUser->id,
            'name' => 'Delicious Food Vendor',
            'shop_name' => 'Delicious Food Shop',
            'slug' => 'delicious-food',
            'description' => 'Test Desc',
            'is_open' => true,
            'is_active' => true,
        ]);

        $food = Food::query()->create([
            'name' => 'Fried Rice',
            'slug' => 'fried-rice',
            'description' => 'Fried Rice portion',
        ]);

        $this->menu = VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'price' => 70.00,
            'cook_time_minutes' => 8,
            'is_available' => true,
            'stock' => 20,
        ]);

        $this->fulfillmentService = app(OrderFulfillmentService::class);
    }

    public function test_valid_transitions_state_machine()
    {
        $order = Order::query()->create([
            'user_id' => $this->user->id,
            'vendor_id' => $this->vendor->id,
            'order_number' => 'TEST-001',
            'status' => 'pending',
            'subtotal' => 70.00,
            'tax' => 4.90,
            'total' => 74.90,
            'ordered_at' => now(),
        ]);

        // pending -> paid
        $order = $this->fulfillmentService->changeStatus($order, 'paid', 'system');
        $this->assertEquals('paid', $order->status);

        // paid -> accepted
        $order = $this->fulfillmentService->changeStatus($order, 'accepted', 'vendor', $this->vendorUser->id);
        $this->assertEquals('accepted', $order->status);

        // accepted -> preparing
        $order = $this->fulfillmentService->changeStatus($order, 'preparing', 'vendor', $this->vendorUser->id);
        $this->assertEquals('preparing', $order->status);

        // preparing -> ready
        $order = $this->fulfillmentService->changeStatus($order, 'ready', 'vendor', $this->vendorUser->id);
        $this->assertEquals('ready', $order->status);

        // ready -> completed
        $order = $this->fulfillmentService->changeStatus($order, 'completed', 'vendor', $this->vendorUser->id);
        $this->assertEquals('completed', $order->status);
        $this->assertNotNull($order->completed_at);
    }

    public function test_invalid_transition_throws_exception()
    {
        $order = Order::query()->create([
            'user_id' => $this->user->id,
            'vendor_id' => $this->vendor->id,
            'order_number' => 'TEST-002',
            'status' => 'pending',
            'subtotal' => 70.00,
            'tax' => 4.90,
            'total' => 74.90,
        ]);

        // Attempt pending -> ready (which is invalid, skipping paid/accepted/preparing)
        $this->expectException(ValidationException::class);
        $this->fulfillmentService->changeStatus($order, 'ready', 'system');
    }

    public function test_cancellation_policy()
    {
        $order = Order::query()->create([
            'user_id' => $this->user->id,
            'vendor_id' => $this->vendor->id,
            'order_number' => 'TEST-003',
            'status' => 'pending',
            'subtotal' => 70.00,
            'tax' => 4.90,
            'total' => 74.90,
        ]);

        // paid -> cancelled is allowed
        $order->update(['status' => 'paid']);
        $order = $this->fulfillmentService->changeStatus($order, 'cancelled', 'user', $this->user->id);
        $this->assertEquals('cancelled', $order->status);

        // Reset to completed
        $order->update(['status' => 'completed']);
        // Completed orders cannot be cancelled
        $this->expectException(ValidationException::class);
        $this->fulfillmentService->changeStatus($order, 'cancelled', 'user', $this->user->id);
    }

    public function test_timeline_and_notification_generation()
    {
        $order = Order::query()->create([
            'user_id' => $this->user->id,
            'vendor_id' => $this->vendor->id,
            'order_number' => 'TEST-004',
            'status' => 'pending',
            'subtotal' => 70.00,
            'tax' => 4.90,
            'total' => 74.90,
        ]);

        $this->fulfillmentService->changeStatus($order, 'paid', 'system');

        // Verify status histories, events and notifications are created automatically
        $this->assertEquals(1, OrderStatusHistory::where('order_id', $order->id)->count());
        $this->assertEquals(1, OrderEvent::where('order_id', $order->id)->count());
        $this->assertEquals(1, OrderNotification::where('order_id', $order->id)->count());
    }

    public function test_immutable_receipt_generation()
    {
        $this->menu->update(['image' => 'menus/fried-rice-history.jpg']);
        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 2, 'Less oil', []);

        $checkoutService = app(CheckoutService::class);
        $session = $checkoutService->createSession($this->user);

        $paymentService = app(PaymentService::class);
        $payment = $paymentService->createPaymentIntent($session->uuid);
        $paymentService->confirmPayment($payment, ['status' => 'paid']);

        $order = Order::where('user_id', $this->user->id)->first();

        // Verify receipt numbers and snapshots exist
        $this->assertNotNull($order->receipt_number);
        $this->assertIsArray($order->receipt_snapshot);
        $this->assertEquals($order->receipt_number, $order->receipt_snapshot['receipt_number']);
        $this->assertEquals('Less oil', $order->receipt_snapshot['items'][0]['notes']);
        $this->assertEquals('Fried Rice', $order->receipt_snapshot['items'][0]['name']);
        $this->assertEquals('menus/fried-rice-history.jpg', $order->receipt_snapshot['items'][0]['image']);
    }

    public function test_reorder_restores_cart()
    {
        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 2, 'No chilli', []);

        $checkoutService = app(CheckoutService::class);
        $session = $checkoutService->createSession($this->user);

        $paymentService = app(PaymentService::class);
        $payment = $paymentService->createPaymentIntent($session->uuid);
        $paymentService->confirmPayment($payment, ['status' => 'paid']);

        $order = Order::where('user_id', $this->user->id)->first();

        // Clear user's cart (already cleared by checkout, let's verify)
        $this->assertEmpty($cartService->getCart($this->user));

        // Reorder
        $this->fulfillmentService->reorder($order->id, $this->user);

        // Cart is restored with correct items, notes, and quantities!
        $cartItems = $cartService->getCart($this->user);
        $this->assertCount(1, $cartItems);
        $this->assertEquals(2, $cartItems->first()->quantity);
        $this->assertEquals('No chilli', $cartItems->first()->note);
    }

    public function test_accepting_an_all_batch_order_marks_it_ready_immediately(): void
    {
        Recipe::query()->create([
            'food_id' => $this->menu->food_id,
            'name' => 'สูตรหม้อ 20 จาน',
            'recipe_type' => 'batch',
            'yield_servings' => 20,
            'cooked_batch_weight_g' => 4000,
            'version' => 1,
            'is_active' => true,
        ]);
        $order = Order::query()->create([
            'user_id' => $this->user->id,
            'vendor_id' => $this->vendor->id,
            'order_number' => 'BATCH-READY-001',
            'status' => 'paid',
            'subtotal' => 70,
            'tax' => 0,
            'total' => 70,
            'ordered_at' => now(),
        ]);
        $orderItem = OrderItem::query()->create([
            'order_id' => $order->id,
            'vendor_menu_id' => $this->menu->id,
            'quantity' => 1,
            'unit_price' => 70,
            'total_price' => 70,
        ]);
        $ticket = KitchenTicket::query()->create([
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'queue_number' => 'A001',
            'status' => 'pending',
            'priority' => 'normal',
            'estimated_minutes' => 0,
        ]);
        $ticket->items()->create([
            'order_item_id' => $orderItem->id,
            'vendor_menu_id' => $this->menu->id,
            'quantity' => 1,
            'station_status' => 'pending',
        ]);

        $this->actingAs($this->vendorUser)
            ->patchJson("/api/vendor/orders/{$order->id}/accept")
            ->assertOk()
            ->assertJsonPath('message', 'ยอมรับคำสั่งซื้อแล้ว อาหารพร้อมเสิร์ฟทันที');

        $order->refresh();
        $this->assertSame('ready', $order->status);
        $this->assertSame('ready', $ticket->fresh()->status);
        $this->assertEquals(3, OrderStatusHistory::where('order_id', $order->id)->count());
        $this->assertTrue($order->estimated_ready_at->diffInSeconds(now()) < 5);
    }

    public function test_mixed_order_waits_only_for_the_per_serving_item(): void
    {
        Recipe::query()->create([
            'food_id' => $this->menu->food_id,
            'name' => 'สูตรหม้อ',
            'recipe_type' => 'batch',
            'yield_servings' => 20,
            'cooked_batch_weight_g' => 4000,
            'version' => 1,
            'is_active' => true,
        ]);
        $madeToOrderFood = Food::query()->create([
            'name' => 'อาหารปรุงต่อจาน',
            'slug' => 'made-to-order-test',
        ]);
        Recipe::query()->create([
            'food_id' => $madeToOrderFood->id,
            'name' => 'สูตรต่อจาน',
            'recipe_type' => 'per_serving',
            'yield_servings' => 1,
            'version' => 1,
            'is_active' => true,
        ]);
        $madeToOrderMenu = VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $madeToOrderFood->id,
            'price' => 60,
            'cook_time_minutes' => 12,
            'is_available' => true,
        ]);
        $order = Order::query()->create([
            'user_id' => $this->user->id,
            'vendor_id' => $this->vendor->id,
            'order_number' => 'MIXED-001',
            'status' => 'paid',
            'subtotal' => 130,
            'tax' => 0,
            'total' => 130,
            'ordered_at' => now(),
        ]);
        foreach ([$this->menu, $madeToOrderMenu] as $menu) {
            OrderItem::query()->create([
                'order_id' => $order->id,
                'vendor_menu_id' => $menu->id,
                'quantity' => 1,
                'unit_price' => $menu->price,
                'total_price' => $menu->price,
            ]);
        }

        $this->actingAs($this->vendorUser)
            ->patchJson("/api/vendor/orders/{$order->id}/accept")
            ->assertOk()
            ->assertJsonPath('message', 'ยอมรับคำสั่งซื้อแล้ว');

        $order->refresh();
        $this->assertSame('accepted', $order->status);
        $this->assertEqualsWithDelta(12, now()->diffInMinutes($order->estimated_ready_at), 1);
    }
}
