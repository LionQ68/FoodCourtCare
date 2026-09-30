<?php

namespace Tests\Feature;

use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminVendorManagementTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();
        $role = Role::query()->firstOrCreate(['slug' => 'admin'], ['name' => 'Admin']);
        $this->admin = User::factory()->create(['role_id' => $role->id, 'is_active' => true]);
    }

    public function test_admin_can_toggle_service_status_without_resubmitting_vendor_name(): void
    {
        $vendor = Vendor::factory()->create([
            'name' => 'ร้านเดิม',
            'slug' => 'original-shop',
            'status' => 'approved',
            'is_active' => true,
        ]);

        $this->actingAs($this->admin)
            ->putJson("/api/admin/vendors/{$vendor->id}", ['is_active' => false])
            ->assertOk()
            ->assertJsonPath('data.is_active', false);

        $vendor->refresh();
        $this->assertFalse($vendor->is_active);
        $this->assertSame('original-shop', $vendor->slug);
    }

    public function test_admin_soft_deletes_lists_and_restores_vendor_without_removing_related_data(): void
    {
        $vendor = Vendor::factory()->create(['status' => 'approved']);

        $this->actingAs($this->admin)
            ->deleteJson("/api/admin/vendors/{$vendor->id}")
            ->assertNoContent();

        $this->assertSoftDeleted('vendors', ['id' => $vendor->id]);
        $this->assertDatabaseHas('users', ['id' => $vendor->user_id]);
        $this->getJson('/api/admin/vendors')
            ->assertOk()
            ->assertJsonMissing(['id' => $vendor->id]);
        $this->getJson('/api/admin/vendors/trash')
            ->assertOk()
            ->assertJsonPath('data.0.id', $vendor->id)
            ->assertJsonPath('data.0.deleted_at', fn ($value) => $value !== null);

        $this->patchJson("/api/admin/vendors/{$vendor->id}/restore")
            ->assertOk()
            ->assertJsonPath('data.id', $vendor->id)
            ->assertJsonPath('data.deleted_at', null);

        $this->assertNull(Vendor::findOrFail($vendor->id)->deleted_at);
    }

    public function test_vendor_owner_cannot_login_while_shop_is_in_trash(): void
    {
        $role = Role::query()->firstOrCreate(['slug' => 'vendor'], ['name' => 'Vendor']);
        $owner = User::factory()->create([
            'role_id' => $role->id,
            'password' => 'test-password-123',
        ]);
        $vendor = Vendor::factory()->create([
            'user_id' => $owner->id,
            'status' => 'approved',
        ]);
        $vendor->delete();

        $this->postJson('/api/auth/login', [
            'email' => $owner->email,
            'password' => 'test-password-123',
        ])->assertForbidden();
    }
}
