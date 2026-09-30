<?php

namespace Tests\Feature;

use App\Models\AdminAnnouncement;
use App\Models\Notification;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminAnnouncementTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    private User $otherAdmin;

    private User $member;

    private User $vendor;

    protected function setUp(): void
    {
        parent::setUp();

        $adminRole = Role::create(['name' => 'Admin', 'slug' => 'admin']);
        $memberRole = Role::create(['name' => 'Member', 'slug' => 'member']);
        $vendorRole = Role::create(['name' => 'Vendor', 'slug' => 'vendor']);
        $this->admin = User::factory()->create(['role_id' => $adminRole->id, 'is_active' => true]);
        $this->otherAdmin = User::factory()->create(['role_id' => $adminRole->id, 'is_active' => true]);
        $this->member = User::factory()->create(['role_id' => $memberRole->id, 'is_active' => true]);
        $this->vendor = User::factory()->create(['role_id' => $vendorRole->id, 'is_active' => true]);
    }

    public function test_admin_can_create_and_change_audience_for_own_announcement(): void
    {
        $response = $this->actingAs($this->admin)->postJson('/api/admin/announcements', [
            'target_role' => 'member',
            'title' => 'แจ้งสมาชิก',
            'message' => 'รายละเอียดประกาศ',
        ])->assertCreated()->assertJsonPath('data.target_role', 'member');

        $id = $response->json('data.id');
        $this->assertDatabaseHas('notifications', [
            'admin_announcement_id' => $id,
            'user_id' => $this->member->id,
            'type' => 'admin.announcement',
        ]);
        $this->assertDatabaseMissing('notifications', [
            'admin_announcement_id' => $id,
            'user_id' => $this->vendor->id,
        ]);

        $this->putJson("/api/admin/announcements/{$id}", [
            'target_role' => 'vendor',
            'title' => 'แจ้งร้านค้า',
            'message' => 'ข้อมูลฉบับแก้ไข',
        ])->assertOk()->assertJsonPath('data.title', 'แจ้งร้านค้า');

        $this->assertDatabaseMissing('notifications', [
            'admin_announcement_id' => $id,
            'user_id' => $this->member->id,
        ]);
        $this->assertDatabaseHas('notifications', [
            'admin_announcement_id' => $id,
            'user_id' => $this->vendor->id,
            'title' => 'แจ้งร้านค้า',
            'deleted_at' => null,
        ]);
    }

    public function test_delete_is_soft_delete_and_restore_makes_announcement_visible_again(): void
    {
        $id = $this->actingAs($this->admin)->postJson('/api/admin/announcements', [
            'target_role' => 'all',
            'title' => 'แจ้งทุกคน',
            'message' => 'ประกาศทดสอบ',
        ])->assertCreated()->json('data.id');

        $this->deleteJson("/api/admin/announcements/{$id}")->assertOk();
        $this->assertSoftDeleted('admin_announcements', ['id' => $id]);
        $this->assertSame(2, Notification::onlyTrashed()->where('admin_announcement_id', $id)->count());

        $this->getJson('/api/admin/announcements?include_deleted=true')
            ->assertOk()
            ->assertJsonPath('data.0.id', $id)
            ->assertJsonPath('data.0.recipient_count', 2)
            ->assertJsonPath('data.0.deleted_at', fn ($value) => $value !== null);
        $this->actingAs($this->member)->getJson('/api/notifications')->assertJsonCount(0, 'data');

        $this->actingAs($this->admin)
            ->patchJson("/api/admin/announcements/{$id}/restore")
            ->assertOk()
            ->assertJsonPath('data.deleted_at', null);
        $this->assertNull(AdminAnnouncement::findOrFail($id)->deleted_at);
        $this->assertSame(2, Notification::where('admin_announcement_id', $id)->count());
    }

    public function test_admin_cannot_manage_another_admin_announcement(): void
    {
        $announcement = AdminAnnouncement::create([
            'admin_id' => $this->otherAdmin->id,
            'target_role' => 'member',
            'title' => 'ของผู้ดูแลคนอื่น',
            'message' => 'ไม่ควรแก้ได้',
        ]);

        $this->actingAs($this->admin)->putJson("/api/admin/announcements/{$announcement->id}", [
            'target_role' => 'all',
            'title' => 'พยายามแก้ไข',
            'message' => 'ไม่สำเร็จ',
        ])->assertNotFound();
        $this->deleteJson("/api/admin/announcements/{$announcement->id}")->assertNotFound();
    }
}
