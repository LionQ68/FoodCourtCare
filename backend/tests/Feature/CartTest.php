<?php

namespace Tests\Feature;

use App\Models\CartItem;
use App\Models\Food;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Models\VendorMenuOption;
use App\Models\VendorMenuOptionGroup;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CartTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private VendorMenu $menu;

    private VendorMenuOptionGroup $optionGroup;

    private VendorMenuOption $option1;

    private VendorMenuOption $option2;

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
            'name' => 'Pad Thai',
            'slug' => 'pad-thai',
            'description' => 'Delicious',
        ]);

        $this->menu = VendorMenu::query()->create([
            'vendor_id' => $vendor->id,
            'food_id' => $food->id,
            'price' => 80.00,
            'cook_time_minutes' => 10,
            'is_available' => true,
            'stock' => 10,
            'daily_limit' => 5,
            'image' => 'menus/pad-thai.jpg',
        ]);

        $this->optionGroup = VendorMenuOptionGroup::query()->create([
            'vendor_menu_id' => $this->menu->id,
            'name' => 'ระดับความเผ็ด',
            'selection_type' => 'single',
            'minimum' => 1,
            'maximum' => 1,
            'sort_order' => 1,
        ]);

        $this->option1 = VendorMenuOption::query()->create([
            'option_group_id' => $this->optionGroup->id,
            'name' => 'เผ็ดน้อย',
            'price_adjustment' => 0.00,
            'is_default' => true,
            'sort_order' => 1,
        ]);

        $this->option2 = VendorMenuOption::query()->create([
            'option_group_id' => $this->optionGroup->id,
            'name' => 'เผ็ดมาก',
            'price_adjustment' => 5.00,
            'is_default' => false,
            'sort_order' => 2,
        ]);
    }

    public function test_can_add_item_to_cart_and_calculate_prices()
    {
        $response = $this->actingAs($this->user)
            ->postJson('/api/cart', [
                'vendor_menu_id' => $this->menu->id,
                'quantity' => 2,
                'note' => 'ขอเผ็ดๆ',
                'selected_options' => [$this->option2->id],
            ]);

        $response->assertStatus(201)
            ->assertJsonPath('success', true);

        $this->assertDatabaseHas('cart_items', [
            'user_id' => $this->user->id,
            'vendor_menu_id' => $this->menu->id,
            'quantity' => 2,
            'unit_price' => 85.00, // 80 base + 5 adjustment
            'subtotal' => 170.00,
        ]);
    }

    public function test_merges_duplicate_items_with_matching_options_and_notes()
    {
        // Add first time
        $this->actingAs($this->user)
            ->postJson('/api/cart', [
                'vendor_menu_id' => $this->menu->id,
                'quantity' => 1,
                'note' => 'ขอเผ็ดๆ',
                'selected_options' => [$this->option2->id],
            ]);

        // Add second time
        $response = $this->actingAs($this->user)
            ->postJson('/api/cart', [
                'vendor_menu_id' => $this->menu->id,
                'quantity' => 2,
                'note' => 'ขอเผ็ดๆ',
                'selected_options' => [$this->option2->id],
            ]);

        $response->assertStatus(201);

        $this->assertEquals(1, CartItem::count());
        $this->assertDatabaseHas('cart_items', [
            'user_id' => $this->user->id,
            'quantity' => 3,
            'unit_price' => 85.00,
            'subtotal' => 255.00,
        ]);
    }

    public function test_can_update_cart_item()
    {
        $item = CartItem::query()->create([
            'user_id' => $this->user->id,
            'vendor_menu_id' => $this->menu->id,
            'quantity' => 1,
            'unit_price' => 80.00,
            'subtotal' => 80.00,
            'selected_options' => [$this->option1->id],
        ]);

        $response = $this->actingAs($this->user)
            ->patchJson('/api/cart/'.$item->id, [
                'quantity' => 3,
                'note' => 'เปลี่ยนเป็นเผ็ดมาก',
                'selected_options' => [$this->option2->id],
            ]);

        $response->assertStatus(200);

        $this->assertDatabaseHas('cart_items', [
            'id' => $item->id,
            'quantity' => 3,
            'unit_price' => 85.00,
            'subtotal' => 255.00,
            'note' => 'เปลี่ยนเป็นเผ็ดมาก',
        ]);
    }

    public function test_stock_is_ignored_while_daily_limit_remains_enforced()
    {
        // Legacy stock is 10, but it no longer limits ordering.
        $this->menu->update(['daily_limit' => 20]);
        $response = $this->actingAs($this->user)
            ->postJson('/api/cart', [
                'vendor_menu_id' => $this->menu->id,
                'quantity' => 11,
                'selected_options' => [$this->option1->id],
            ]);

        $response->assertCreated();
        $this->assertSame(10, $this->menu->refresh()->stock);

        // Daily limit remains an ordering policy and is still enforced.
        $this->menu->update(['daily_limit' => 5]);
        $response = $this->actingAs($this->user)
            ->postJson('/api/cart', [
                'vendor_menu_id' => $this->menu->id,
                'quantity' => 6,
                'selected_options' => [$this->option1->id],
            ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['daily_limit']);
    }

    public function test_validation_enforces_option_min_max_selections()
    {
        // Option group requires exactly 1 selection
        $response = $this->actingAs($this->user)
            ->postJson('/api/cart', [
                'vendor_menu_id' => $this->menu->id,
                'quantity' => 1,
                'selected_options' => [], // 0 selections is less than minimum 1
            ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['selected_options']);

        $response = $this->actingAs($this->user)
            ->postJson('/api/cart', [
                'vendor_menu_id' => $this->menu->id,
                'quantity' => 1,
                'selected_options' => [$this->option1->id, $this->option2->id], // 2 selections is more than maximum 1
            ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['selected_options']);
    }

    public function test_can_fetch_cart_and_summary()
    {
        CartItem::query()->create([
            'user_id' => $this->user->id,
            'vendor_menu_id' => $this->menu->id,
            'quantity' => 2,
            'unit_price' => 85.00,
            'subtotal' => 170.00,
            'selected_options' => [$this->option2->id],
        ]);

        $response = $this->actingAs($this->user)->getJson('/api/cart');
        $response->assertStatus(200)
            ->assertJsonCount(1, 'data');

        $response = $this->actingAs($this->user)->getJson('/api/cart/summary');
        $response->assertStatus(200)
            ->assertJsonPath('data.subtotal', 170)
            ->assertJsonPath('data.service_fee', 0)
            ->assertJsonPath('data.vat', 0)
            ->assertJsonPath('data.grand_total', 170)
            ->assertJsonPath('data.items.0.image', 'menus/pad-thai.jpg')
            ->assertJsonPath('data.items.0.image_url', 'http://localhost/api/media/menus/pad-thai.jpg');
    }
}
