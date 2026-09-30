<?php

namespace Tests\Feature;

use App\Models\Order;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Services\OrderFulfillmentService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MemberNotificationFlowTest extends TestCase
{
    use RefreshDatabase;

    public function test_member_receives_payment_completed_and_admin_notifications(): void
    {
        $adminRole = Role::create(['name' => 'Admin', 'slug' => 'admin']);
        $memberRole = Role::create(['name' => 'Member', 'slug' => 'member']);
        $vendorRole = Role::create(['name' => 'Vendor', 'slug' => 'vendor']);
        $admin = User::factory()->create(['role_id' => $adminRole->id, 'is_active' => true]);
        $member = User::factory()->create(['role_id' => $memberRole->id, 'is_active' => true]);
        $vendorOwner = User::factory()->create(['role_id' => $vendorRole->id, 'is_active' => true]);
        $vendor = Vendor::factory()->create(['user_id' => $vendorOwner->id, 'status' => 'approved']);
        $order = Order::factory()->create([
            'user_id' => $member->id,
            'vendor_id' => $vendor->id,
            'status' => 'paid',
        ]);

        $fulfillment = app(OrderFulfillmentService::class);
        $fulfillment->dispatchNotifications($order, 'paid');
        $fulfillment->dispatchNotifications($order, 'completed');

        $this->actingAs($admin)->postJson('/api/admin/announcements', [
            'target_role' => 'member',
            'title' => 'ประกาศถึงสมาชิก',
            'message' => 'กรุณาตรวจสอบข่าวสารล่าสุด',
        ])->assertCreated();

        $this->actingAs($member)->getJson('/api/notifications')
            ->assertOk()
            ->assertJsonPath('unread_count', 3)
            ->assertJsonCount(3, 'data')
            ->assertJsonPath('data.0.type', 'admin.announcement')
            ->assertJsonPath('data.1.type', 'order.status_changed')
            ->assertJsonPath('data.1.data.status', 'completed')
            ->assertJsonPath('data.2.type', 'order.status_changed')
            ->assertJsonPath('data.2.data.status', 'paid');

        $this->actingAs($vendorOwner)->getJson('/api/notifications')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }
}
