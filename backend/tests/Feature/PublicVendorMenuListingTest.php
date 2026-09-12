<?php

namespace Tests\Feature;

use App\Models\Food;
use App\Models\Menu;
use App\Models\Vendor;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PublicVendorMenuListingTest extends TestCase
{
    use RefreshDatabase;

    public function test_public_menu_list_can_be_filtered_by_vendor(): void
    {
        $requestedVendor = Vendor::factory()->create();
        $otherVendor = Vendor::factory()->create();

        $requestedMenu = Menu::query()->create([
            'vendor_id' => $requestedVendor->id,
            'food_id' => Food::factory()->create()->id,
            'price' => 60,
            'cook_time_minutes' => 10,
            'is_available' => true,
        ]);
        Menu::query()->create([
            'vendor_id' => $requestedVendor->id,
            'food_id' => Food::factory()->create()->id,
            'price' => 70,
            'cook_time_minutes' => 12,
            'is_available' => false,
        ]);
        Menu::query()->create([
            'vendor_id' => $otherVendor->id,
            'food_id' => Food::factory()->create()->id,
            'price' => 80,
            'cook_time_minutes' => 15,
            'is_available' => true,
        ]);

        $response = $this->getJson('/api/menus?vendor_id='.$requestedVendor->id);

        $response->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $requestedMenu->id)
            ->assertJsonPath('data.0.vendor.id', $requestedVendor->id);
    }

    public function test_public_menu_vendor_filter_rejects_unknown_vendor(): void
    {
        $this->getJson('/api/menus?vendor_id=999999')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('vendor_id');
    }
}
