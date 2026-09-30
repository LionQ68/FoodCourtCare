<?php

namespace Tests\Feature;

use App\Models\Menu;
use App\Models\Notification;
use App\Models\Order;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\ApprovalNotificationService;
use App\Services\NotificationService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class VendorNotificationFlowTest extends TestCase
{
    use RefreshDatabase;

    public function test_vendor_receives_approval_order_and_admin_announcement_notifications(): void
    {
        $adminRole = Role::create(['name' => 'Admin', 'slug' => 'admin']);
        $memberRole = Role::create(['name' => 'Member', 'slug' => 'member']);
        $vendorRole = Role::create(['name' => 'Vendor', 'slug' => 'vendor']);
        $admin = User::factory()->create(['role_id' => $adminRole->id, 'is_active' => true]);
        $member = User::factory()->create(['role_id' => $memberRole->id, 'is_active' => true]);
        $owner = User::factory()->create(['role_id' => $vendorRole->id, 'is_active' => true]);
        $vendor = Vendor::factory()->create(['user_id' => $owner->id, 'status' => 'approved']);

        $vendorMenu = VendorMenu::factory()->create([
            'vendor_id' => $vendor->id,
            'approval_status' => 'pending',
        ]);
        $menu = Menu::findOrFail($vendorMenu->id);
        DB::transaction(fn () => app(ApprovalNotificationService::class)->notify($menu, 'approved'));
        $this->assertDatabaseHas('notifications', [
            'user_id' => $owner->id,
            'type' => 'menu.approved',
        ]);

        $order = Order::factory()->create([
            'user_id' => $member->id,
            'vendor_id' => $vendor->id,
            'status' => 'paid',
        ]);
        DB::transaction(fn () => app(NotificationService::class)->vendorOrder($order));
        $this->assertDatabaseHas('notifications', [
            'user_id' => $owner->id,
            'type' => 'order.vendor_new',
        ]);

        $this->actingAs($admin)->postJson('/api/admin/announcements', [
            'target_role' => 'vendor',
            'title' => 'ประกาศถึงร้านค้า',
            'message' => 'กรุณาตรวจสอบข้อมูลล่าสุด',
        ])->assertCreated();
        $this->assertDatabaseHas('notifications', [
            'user_id' => $owner->id,
            'type' => 'admin.announcement',
            'title' => 'ประกาศถึงร้านค้า',
        ]);
        $this->assertDatabaseMissing('notifications', [
            'user_id' => $member->id,
            'type' => 'admin.announcement',
        ]);

        $this->actingAs($owner)->getJson('/api/notifications')
            ->assertOk()
            ->assertJsonPath('unread_count', 3)
            ->assertJsonCount(3, 'data');
        $this->assertSame(
            ['admin.announcement', 'order.vendor_new', 'menu.approved'],
            Notification::where('user_id', $owner->id)->latest('id')->pluck('type')->all()
        );
    }
}
