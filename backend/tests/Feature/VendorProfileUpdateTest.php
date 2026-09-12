<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class VendorProfileUpdateTest extends TestCase
{
    use RefreshDatabase;

    public function test_vendor_can_change_category_without_overwriting_slug(): void
    {
        $role = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $user = User::factory()->create(['role_id' => $role->id]);
        $oldCategory = Category::factory()->create();
        $newCategory = Category::factory()->create();

        Vendor::factory()->create(['slug' => '']);
        $vendor = Vendor::factory()->create([
            'user_id' => $user->id,
            'name' => 'ร้านกระทะเหล็ก เด็กมอ',
            'slug' => 'vendor-main-shop',
            'category_id' => $oldCategory->id,
        ]);

        $response = $this->actingAs($user)->putJson('/api/vendor/profile', [
            'shop_name' => $vendor->name,
            'description' => $vendor->description,
            'phone' => $vendor->phone,
            'building' => $vendor->building,
            'booth_number' => $vendor->booth_number,
            'opens_at' => '08:00',
            'closes_at' => '20:00',
            'category_id' => $newCategory->id,
        ]);

        $response->assertOk()
            ->assertJsonPath('data.category_id', $newCategory->id);

        $this->assertDatabaseHas('vendors', [
            'id' => $vendor->id,
            'slug' => 'vendor-main-shop',
            'category_id' => $newCategory->id,
        ]);
    }

    public function test_profile_update_keeps_existing_category_when_it_is_not_submitted(): void
    {
        $role = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $user = User::factory()->create(['role_id' => $role->id]);
        $category = Category::factory()->create();
        $vendor = Vendor::factory()->create([
            'user_id' => $user->id,
            'category_id' => $category->id,
        ]);

        $response = $this->actingAs($user)->putJson('/api/vendor/profile', [
            'shop_name' => $vendor->name,
            'description' => 'อัปเดตรายละเอียดร้าน',
            'phone' => $vendor->phone,
            'building' => $vendor->building,
            'booth_number' => $vendor->booth_number,
            'opens_at' => '08:00',
            'closes_at' => '20:00',
        ]);

        $response->assertOk();
        $this->assertDatabaseHas('vendors', [
            'id' => $vendor->id,
            'category_id' => $category->id,
        ]);
    }

    public function test_vendor_can_upload_payment_qr_from_settings(): void
    {
        Storage::fake('public');
        $role = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $user = User::factory()->create(['role_id' => $role->id]);
        $vendor = Vendor::factory()->create(['user_id' => $user->id]);
        $png = base64_decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
            true,
        );

        $response = $this->actingAs($user)->post('/api/vendor/profile', [
            '_method' => 'PUT',
            'shop_name' => $vendor->name,
            'payment_qr' => UploadedFile::fake()->createWithContent('shop-qr.png', $png),
        ]);

        $response->assertOk();
        $vendor->refresh();
        $this->assertStringStartsWith('vendors/payment-qr/', $vendor->payment_qr);
        Storage::disk('public')->assertExists($vendor->payment_qr);
        $response->assertJsonPath(
            'data.payment_qr_url',
            'http://localhost/storage/'.$vendor->payment_qr,
        );
    }
}
