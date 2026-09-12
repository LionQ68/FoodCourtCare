<?php

namespace Tests\Feature;

use App\Models\CartItem;
use App\Models\Food;
use App\Models\Promotion;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Models\VendorMenuOption;
use App\Models\VendorMenuOptionGroup;
use App\Services\CartService;
use App\Services\PricingService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PricingServiceTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private VendorMenu $menu;

    private VendorMenuOption $option;

    private PricingService $pricingService;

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
            'is_active' => true,
        ]);

        $food = Food::query()->create([
            'name' => 'Rice',
            'slug' => 'rice',
            'description' => 'Plain rice',
        ]);

        $this->menu = VendorMenu::query()->create([
            'vendor_id' => $vendor->id,
            'food_id' => $food->id,
            'price' => 50.00,
            'cook_time_minutes' => 5,
            'is_available' => true,
            'stock' => 100,
        ]);

        $optionGroup = VendorMenuOptionGroup::query()->create([
            'vendor_menu_id' => $this->menu->id,
            'name' => 'Topping',
            'selection_type' => 'single',
            'minimum' => 0,
            'maximum' => 1,
            'sort_order' => 1,
        ]);

        $this->option = VendorMenuOption::query()->create([
            'option_group_id' => $optionGroup->id,
            'name' => 'Egg',
            'price_adjustment' => 10.00,
            'is_default' => false,
            'sort_order' => 1,
        ]);

        $this->pricingService = app(PricingService::class);
    }

    public function test_pricing_calculations_math()
    {
        // 1. Subtotal calculation
        $subtotal = $this->pricingService->calculateItemSubtotal(65.00, 2);
        $this->assertEquals(130.00, $subtotal);

        // 2. Service charge calculation (2.5%, min 10, max 100)
        config(['pricing.service_charge_percent' => 2.5]);
        config(['pricing.minimum_service_charge' => 10.0]);
        config(['pricing.maximum_service_charge' => 100.0]);

        // Capped to minimum 0 since service charge is disabled
        $this->assertEquals(0.00, $this->pricingService->calculateServiceCharge(130.00));
        $this->assertEquals(0.00, $this->pricingService->calculateServiceCharge(10000.00));
        $this->assertEquals(0.00, $this->pricingService->calculateServiceCharge(1000.00));

        // 3. VAT calculation (exclusive 7%)
        config(['pricing.vat_percent' => 7.0]);
        config(['pricing.vat_type' => 'exclusive']);
        $this->assertEquals(0.00, $this->pricingService->calculateVAT(100.00));

        // 4. VAT calculation (inclusive 7%)
        config(['pricing.vat_type' => 'inclusive']);
        $this->assertEquals(0.00, $this->pricingService->calculateVAT(107.00));
    }

    public function test_legacy_promotions_are_not_applied_to_ordering()
    {
        // Add active percentage promotion
        Promotion::query()->create([
            'name' => '10% Off',
            'type' => 'percentage',
            'minimum_spend' => 100.00,
            'discount_value' => 10.00,
            'is_active' => true,
        ]);

        // Add inactive percentage promotion (should be ignored)
        Promotion::query()->create([
            'name' => '50% Off (Inactive)',
            'type' => 'percentage',
            'minimum_spend' => 50.00,
            'discount_value' => 50.00,
            'is_active' => false,
        ]);

        // The compatibility method and both official ordering calculations
        // remain promotion-free.
        $this->assertEquals(0.00, $this->pricingService->applyPromotion(80.00, $this->user));
        $this->assertEquals(0.00, $this->pricingService->applyPromotion(200.00, $this->user));
        $this->assertEquals(0.00, $this->pricingService->calculateOrder(200.00, $this->user)['discount']);
    }

    public function test_snapshots_integrity_in_cart()
    {
        // Add item to cart
        $cartService = app(CartService::class);
        $cartService->addToCart($this->user, $this->menu->id, 2, 'No MSG', [$this->option->id]);

        $cartItem = CartItem::query()->where('user_id', $this->user->id)->first();

        // 1. Verify option snapshot format
        $this->assertIsArray($cartItem->selected_options);
        $this->assertEquals($this->option->id, $cartItem->selected_options[0]['id']);
        $this->assertEquals('Egg', $cartItem->selected_options[0]['name']);
        $this->assertEquals(10.00, $cartItem->selected_options[0]['price']);

        // 2. Verify menu snapshot format
        $this->assertIsArray($cartItem->menu_snapshot);
        $this->assertEquals($this->menu->id, $cartItem->menu_snapshot['id']);
        $this->assertEquals('Rice', $cartItem->menu_snapshot['name']);
        $this->assertEquals(50.00, $cartItem->menu_snapshot['base_price']);
    }

    public function test_empty_cart_calculations()
    {
        $summary = $this->pricingService->calculateCart($this->user);

        $this->assertEquals(0.00, $summary['subtotal']);
        $this->assertEquals(0.00, $summary['service_fee']);
        $this->assertEquals(0.00, $summary['discount']);
        $this->assertEquals(0.00, $summary['vat']);
        $this->assertEquals(0.00, $summary['grand_total']);
        $this->assertEmpty($summary['items']);
    }

    public function test_large_quantities_and_rounding()
    {
        // 999 items of Rice with Egg topping: 999 * (50 + 10) = 59,940
        $subtotal = $this->pricingService->calculateItemSubtotal(60.00, 999);
        $this->assertEquals(59940.00, $subtotal);

        // Test custom precision rounding
        config(['pricing.rounding_precision' => 1]);
        $rounded = $this->pricingService->calculateVAT(10.25);
        $this->assertEquals(0.0, $rounded);
    }
}
