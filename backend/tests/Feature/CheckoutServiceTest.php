<?php

namespace Tests\Feature;

use App\Models\Food;
use App\Models\Promotion;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\CartService;
use App\Services\CheckoutService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Validation\ValidationException;
use Tests\TestCase;

class CheckoutServiceTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private VendorMenu $menu;

    private CheckoutService $checkoutService;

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
            'name' => 'Noodles',
            'slug' => 'noodles',
            'description' => 'Tasty noodles',
        ]);

        $this->menu = VendorMenu::query()->create([
            'vendor_id' => $vendor->id,
            'food_id' => $food->id,
            'price' => 80.00,
            'cook_time_minutes' => 10,
            'is_available' => true,
            'stock' => 10, // Stock is 10
        ]);

        $this->checkoutService = app(CheckoutService::class);
    }

    public function test_checkout_fails_on_empty_cart()
    {
        $this->expectException(ValidationException::class);
        $this->checkoutService->createSession($this->user);
    }

    public function test_checkout_sessions_do_not_reserve_or_limit_stock()
    {
        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 12, null, []);

        $session = $this->checkoutService->createSession($this->user);

        $this->assertEquals('draft', $session->status);
        $this->assertEquals(12 * 80.00, $session->subtotal);

        // Cart remains visible until the payment has fully completed.
        $this->assertCount(1, $cartService->getCart($this->user));

        // A concurrent draft checkout does not reserve or consume stock.
        $user2 = User::factory()->create(['role_id' => $this->user->role_id]);
        $cartService->addToCart($user2, $this->menu->id, 15, null, []);

        $session2 = $this->checkoutService->createSession($user2);
        $this->assertEquals('draft', $session2->status);
        $this->assertSame(10, $this->menu->refresh()->stock);
    }

    public function test_expired_session_changes_status_without_stock_mutation()
    {
        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 8, null, []);

        $session = $this->checkoutService->createSession($this->user);

        // Move time past expiration
        $session->update([
            'expires_at' => now()->subMinutes(1),
        ]);

        // A second checkout remains independent of the first session.
        $user2 = User::factory()->create(['role_id' => $this->user->role_id]);
        $cartService->addToCart($user2, $this->menu->id, 5, null, []);

        $session2 = $this->checkoutService->createSession($user2);
        $this->assertEquals('draft', $session2->status);

        // Verify session 1 is expired on retrieval
        $fetched = $this->checkoutService->getSession($session->uuid);
        $this->assertEquals('expired', $fetched->status);
        $this->assertSame(10, $this->menu->refresh()->stock);
    }

    public function test_cancellation_changes_status_without_stock_mutation()
    {
        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 8, null, []);

        $session = $this->checkoutService->createSession($this->user);

        $this->checkoutService->cancelSession($session->uuid);

        $user2 = User::factory()->create(['role_id' => $this->user->role_id]);
        $cartService->addToCart($user2, $this->menu->id, 5, null, []);

        $session2 = $this->checkoutService->createSession($user2);
        $this->assertEquals('draft', $session2->status);
        $this->assertSame(10, $this->menu->refresh()->stock);
    }

    public function test_checkout_ignores_legacy_promotions(): void
    {
        Promotion::query()->create([
            'name' => 'Legacy Vendor Promotion',
            'type' => 'percentage',
            'minimum_spend' => 1,
            'discount_value' => 50,
            'is_active' => true,
        ]);

        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 2, null, []);

        $session = $this->checkoutService->createSession($this->user);

        $this->assertEquals(0.0, (float) $session->discount);
        $this->assertNull($session->promotion_snapshot);
    }

    public function test_snapshots_integrity_in_checkout()
    {
        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 2, 'No chilli', []);

        $session = $this->checkoutService->createSession($this->user);
        $item = $session->items()->first();

        // Verify menu snapshot format
        $this->assertEquals('Noodles', $item->menu_snapshot['name']);
        $this->assertEquals(80.00, $item->menu_snapshot['base_price']);
    }
}
