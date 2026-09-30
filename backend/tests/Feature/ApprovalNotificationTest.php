<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Menu;
use App\Models\NotificationOutbox;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\ApprovalNotificationService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class ApprovalNotificationTest extends TestCase
{
    use RefreshDatabase;

    public function test_registration_enqueues_admin_and_pending_owner_notices(): void
    {
        Storage::fake('public');
        $role = Role::firstOrCreate(['slug' => 'admin'], ['name' => 'Admin']);
        $admin = User::factory()->create(['role_id' => $role->id, 'is_active' => true]);
        $category = Category::create(['name' => 'Food', 'slug' => 'food']);
        $this->postJson('/api/vendor/register', [
            'name' => 'Owner', 'email' => 'owner@example.test', 'phone' => '0812345678',
            'password' => 'test-password-123', 'shop_name' => 'Phase Four Shop',
            'category_id' => $category->id, 'building' => 'A', 'booth_number' => '1',
            'opening_time' => '08:00', 'closing_time' => '20:00',
            'logo' => UploadedFile::fake()->createWithContent('logo.png', base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=')),
            'cover' => UploadedFile::fake()->createWithContent('cover.png', base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=')),
        ])->assertCreated();
        $vendor = Vendor::firstOrFail();
        $this->assertDatabaseHas('notification_outbox', ['user_id' => $admin->id, 'type' => 'vendor.submitted']);
        $this->assertDatabaseHas('notification_outbox', ['user_id' => $vendor->user_id, 'type' => 'vendor.pending']);
        $this->assertFalse($vendor->owner->is_active);
    }

    public function test_submissions_results_retries_and_new_review_cycles(): void
    {
        $role = Role::firstOrCreate(['slug' => 'admin'], ['name' => 'Admin']);
        $admin = User::factory()->create(['role_id' => $role->id, 'is_active' => true]);
        $inactive = User::factory()->create(['role_id' => $role->id, 'is_active' => false]);
        $owner = User::factory()->create();
        $other = User::factory()->create();
        $vendor = Vendor::factory()->create(['user_id' => $owner->id, 'status' => 'pending']);
        $vm = VendorMenu::factory()->create(['vendor_id' => $vendor->id, 'approval_status' => 'pending']);
        $menu = Menu::findOrFail($vm->id);
        $service = app(ApprovalNotificationService::class);
        DB::transaction(function () use ($service, $vendor, $menu) {
            foreach ([$vendor, $menu] as $record) {
                $service->notify($record, 'pending', true);
                $service->notify($record, 'pending', true);
            }
        });
        $this->assertDatabaseCount('notification_outbox', 4);
        foreach ([$inactive, $other] as $user) {
            $this->assertDatabaseMissing('notification_outbox', ['user_id' => $user->id]);
        }
        $this->actingAs($admin);
        foreach (['approved', 'approved', 'rejected', 'pending', 'approved'] as $status) {
            $this->patchJson("/api/admin/menus/{$menu->id}/status", ['status' => $status])->assertOk();
            $this->patchJson("/api/admin/vendors/{$vendor->id}/status", ['status' => $status, 'rejection_note' => 'ตรวจสอบข้อมูลร้าน'])->assertOk();
        }
        $this->assertSame(2, NotificationOutbox::where('type', 'menu.approved')->count());
        $this->assertSame(2, NotificationOutbox::where('type', 'vendor.approved')->count());
        $this->assertSame(1, NotificationOutbox::where('type', 'vendor.rejected')->count());
        $this->assertStringContainsString('ตรวจสอบข้อมูลร้าน', NotificationOutbox::where('type', 'vendor.rejected')->firstOrFail()->message);
        foreach (NotificationOutbox::where('user_id', $admin->id)->get() as $event) {
            $this->assertStringEndsWith('.submitted', $event->type);
            $this->assertArrayNotHasKey('payment_id', $event->data);
        }
        $count = NotificationOutbox::count();
        DB::beginTransaction();
        $service->notify($menu, 'rejected');
        DB::rollBack();
        $this->assertSame($count, NotificationOutbox::count());
        $this->artisan('notifications:deliver')->assertSuccessful();
        $this->artisan('notifications:deliver')->assertSuccessful();
        $this->assertDatabaseCount('notifications', $count);
        $this->actingAs($other)->patchJson("/api/admin/menus/{$menu->id}/status", ['status' => 'approved'])->assertForbidden();
    }
}
