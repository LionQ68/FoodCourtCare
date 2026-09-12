<?php

namespace Tests\Feature;

use App\Models\Food;
use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\InventoryItem;
use App\Models\InventoryTransaction;
use App\Models\KitchenTicket;
use App\Models\Order;
use App\Models\Payment;
use App\Models\Recipe;
use App\Models\RecipeIngredient;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Models\Warehouse;
use App\Services\CartService;
use App\Services\CheckoutService;
use App\Services\PaymentService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Validation\ValidationException;
use Tests\TestCase;

class PaymentServiceTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private VendorMenu $menu;

    private Ingredient $ingredient;

    private Warehouse $warehouse;

    private PaymentService $paymentService;

    protected function setUp(): void
    {
        parent::setUp();

        $memberRole = Role::query()->create(['name' => 'Member', 'slug' => 'member']);
        $this->user = User::factory()->create(['role_id' => $memberRole->id]);

        $vendor = Vendor::query()->create([
            'name' => 'Test Vendor',
            'shop_name' => 'Test Shop',
            'slug' => 'test-vendor',
            'description' => 'Test Desc',
            'is_open' => true,
            'is_active' => true,
        ]);

        $food = Food::query()->create([
            'name' => 'Curry',
            'slug' => 'curry',
            'description' => 'Spicy curry',
        ]);

        $this->menu = VendorMenu::query()->create([
            'vendor_id' => $vendor->id,
            'food_id' => $food->id,
            'price' => 100.00,
            'cook_time_minutes' => 12,
            'is_available' => true,
            'stock' => 50, // portions stock
        ]);

        // Warehouse & Ingredients Setup
        $this->warehouse = Warehouse::query()->create([
            'name' => 'Main Kitchen Warehouse',
            'code' => 'WH01',
            'is_active' => true,
        ]);

        $cat = IngredientCategory::firstOrCreate(['name' => 'Spices']);
        $this->ingredient = Ingredient::query()->create([
            'name' => 'Curry Paste',
            'category_id' => $cat->id,
            'base_unit' => 'g',
            'weight_per_unit' => 1.0,
            'cost_per_unit' => 1.50,
            'is_active' => true,
        ]);

        // Portions Stocking inside inventory_items
        InventoryItem::query()->create([
            'warehouse_id' => $this->warehouse->id,
            'ingredient_id' => $this->ingredient->id,
            'quantity' => 500.00, // 500g of Curry Paste
            'reserved_quantity' => 0.00,
            'available_quantity' => 500.00,
            'average_cost' => 1.50,
            'last_cost' => 1.50,
        ]);

        // Recipe Setup: Curry needs 50g of Curry Paste per portion
        $recipe = Recipe::query()->create([
            'food_id' => $food->id,
            'name' => 'Curry Recipe',
            'instructions' => 'Mix everything',
        ]);

        RecipeIngredient::query()->create([
            'recipe_id' => $recipe->id,
            'ingredient_id' => $this->ingredient->id,
            'quantity' => 50.00, // 50g needed
        ]);

        // Mock Inventory Repository bind or setup
        $this->paymentService = app(PaymentService::class);
    }

    public function test_payment_intent_generation()
    {
        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 2, null, []);

        $checkoutService = app(CheckoutService::class);
        $session = $checkoutService->createSession($this->user);

        $payment = $this->paymentService->createPaymentIntent($session->uuid);

        $this->assertEquals('pending', $payment->status);
        $this->assertEquals($session->grand_total, $payment->amount);
        $this->assertStringStartsWith('dummy_ref_', $payment->provider_reference);
    }

    public function test_payment_callback_confirms_orders_without_any_inventory_deduction()
    {
        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 3, 'Extra Spicy', []); // Portions count = 3

        $checkoutService = app(CheckoutService::class);
        $session = $checkoutService->createSession($this->user);

        $payment = $this->paymentService->createPaymentIntent($session->uuid);

        // Confirming payment
        $this->paymentService->confirmPayment($payment, ['status' => 'paid']);

        // 1. Payment status is now paid
        $payment->refresh();
        $this->assertEquals('paid', $payment->status);

        // 2. Orders were generated and status is paid
        $order = Order::where('user_id', $this->user->id)->first();
        $this->assertNotNull($order);
        $this->assertEquals('paid', $order->status);

        // 3. Legacy VendorMenu stock remains unchanged.
        $this->menu->refresh();
        $this->assertEquals(50, $this->menu->stock);

        // 4. Recipe ingredients are nutrition references and do not affect inventory.
        $inv = InventoryItem::where('warehouse_id', $this->warehouse->id)
            ->where('ingredient_id', $this->ingredient->id)
            ->first();
        $this->assertEquals(500.00, $inv->quantity);

        // 5. No ingredient stock transaction is generated from the recipe.
        $tx = InventoryTransaction::where('warehouse_id', $this->warehouse->id)
            ->where('ingredient_id', $this->ingredient->id)
            ->first();
        $this->assertNull($tx);

        // 6. Kitchen tickets created
        $ticket = KitchenTicket::where('order_id', $order->id)->first();
        $this->assertNotNull($ticket);
        $this->assertEquals('pending', $ticket->status);
    }

    public function test_idempotent_callback_protection()
    {
        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 1, null, []);

        $checkoutService = app(CheckoutService::class);
        $session = $checkoutService->createSession($this->user);

        $payment = $this->paymentService->createPaymentIntent($session->uuid);

        // Confirm 1
        $this->paymentService->confirmPayment($payment, ['status' => 'paid']);
        $this->assertEquals(1, Order::where('user_id', $this->user->id)->count());

        // Confirm 2 (should run idempotently and NOT create double orders or double tickets!)
        $this->paymentService->confirmPayment($payment, ['status' => 'paid']);
        $this->assertEquals(1, Order::where('user_id', $this->user->id)->count());
        $this->assertSame(50, $this->menu->refresh()->stock);
        $this->assertEquals(
            500.00,
            (float) InventoryItem::query()
                ->where('warehouse_id', $this->warehouse->id)
                ->where('ingredient_id', $this->ingredient->id)
                ->value('quantity')
        );
        $this->assertSame(0, InventoryTransaction::query()->count());
    }

    public function test_counter_payment_creates_order_without_inventory_deduction(): void
    {
        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 4, null, []);

        $session = app(CheckoutService::class)->createSession($this->user);
        $payment = $this->paymentService->createPaymentIntent($session->uuid, 'counter');

        $this->assertSame('pending', $payment->status);
        $this->assertSame(1, Order::query()->where('user_id', $this->user->id)->count());
        $this->assertSame(50, $this->menu->refresh()->stock);
        $this->assertEquals(
            500.00,
            (float) InventoryItem::query()
                ->where('warehouse_id', $this->warehouse->id)
                ->where('ingredient_id', $this->ingredient->id)
                ->value('quantity')
        );
        $this->assertSame(0, InventoryTransaction::query()->count());
    }

    public function test_expired_checkout_fails_payment()
    {
        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 1, null, []);

        $checkoutService = app(CheckoutService::class);
        $session = $checkoutService->createSession($this->user);

        // Expire session
        $session->update([
            'expires_at' => now()->subMinutes(1),
        ]);

        $this->expectException(ValidationException::class);
        $this->paymentService->createPaymentIntent($session->uuid);
    }

    public function test_refund_cancels_orders()
    {
        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 2, null, []);

        $checkoutService = app(CheckoutService::class);
        $session = $checkoutService->createSession($this->user);

        $payment = $this->paymentService->createPaymentIntent($session->uuid);
        $this->paymentService->confirmPayment($payment, ['status' => 'paid']);

        // Issue refund
        $this->paymentService->refundPayment($payment->id);

        $payment->refresh();
        $this->assertEquals('refunded', $payment->status);

        $order = Order::where('user_id', $this->user->id)->first();
        $this->assertEquals('cancelled', $order->status);
    }
}
