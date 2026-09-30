<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Food;
use App\Models\Review;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminDashboardTest extends TestCase
{
    use RefreshDatabase;

    public function test_dashboard_returns_governance_metrics_and_approval_queue(): void
    {
        $adminRole = Role::create(['name' => 'Admin', 'slug' => 'admin']);
        $memberRole = Role::create(['name' => 'Member', 'slug' => 'member']);
        $vendorRole = Role::create(['name' => 'Vendor', 'slug' => 'vendor']);

        $admin = User::factory()->create(['role_id' => $adminRole->id]);
        $firstMember = User::factory()->create(['role_id' => $memberRole->id]);
        $secondMember = User::factory()->create(['role_id' => $memberRole->id]);
        $vendorOwner = User::factory()->create(['role_id' => $vendorRole->id]);
        $otherVendorOwner = User::factory()->create(['role_id' => $vendorRole->id]);

        $pendingVendor = Vendor::factory()->create([
            'user_id' => $vendorOwner->id,
            'status' => 'pending',
            'phone' => '0812345678',
            'created_at' => now()->subDays(2),
        ]);
        $approvedVendor = Vendor::factory()->create([
            'user_id' => $otherVendorOwner->id,
            'status' => 'approved',
        ]);

        $category = Category::factory()->create();
        $pendingFood = Food::factory()->create(['category_id' => $category->id]);
        $approvedFood = Food::factory()->create(['category_id' => $category->id]);
        $pendingMenu = VendorMenu::factory()->create([
            'vendor_id' => $pendingVendor->id,
            'food_id' => $pendingFood->id,
            'approval_status' => 'pending',
            'cook_time_minutes' => 10,
            'created_at' => now()->subDay(),
        ]);
        VendorMenu::factory()->create([
            'vendor_id' => $approvedVendor->id,
            'food_id' => $approvedFood->id,
            'approval_status' => 'approved',
        ]);

        Review::create([
            'user_id' => $firstMember->id,
            'vendor_id' => $approvedVendor->id,
            'rating' => 5,
            'comment' => 'ดีมาก',
        ]);
        Review::create([
            'user_id' => $secondMember->id,
            'vendor_id' => $approvedVendor->id,
            'rating' => 2,
            'comment' => 'ควรปรับปรุง',
            'moderation_status' => 'hidden',
        ]);

        $this->actingAs($admin)
            ->getJson('/api/admin/dashboard')
            ->assertOk()
            ->assertJsonPath('summary.members_count', 2)
            ->assertJsonPath('summary.vendors_count', 2)
            ->assertJsonPath('summary.pending_vendors_count', 1)
            ->assertJsonPath('summary.pending_menus_count', 1)
            ->assertJsonPath('summary.menus_count', 2)
            ->assertJsonPath('summary.reviews_count', 2)
            ->assertJsonPath('summary.published_reviews_count', 1)
            ->assertJsonPath('summary.hidden_reviews_count', 1)
            ->assertJsonCount(2, 'approval_queue.data')
            ->assertJsonPath('approval_queue.data.0.type', 'vendor')
            ->assertJsonPath('approval_queue.data.0.id', $pendingVendor->id)
            ->assertJsonPath('approval_queue.data.1.type', 'menu')
            ->assertJsonPath('approval_queue.data.1.id', $pendingMenu->id)
            ->assertJsonPath('approval_queue.meta.current_page', 1)
            ->assertJsonPath('approval_queue.meta.total', 2)
            ->assertJsonPath('approval_queue.meta.last_page', 1);
    }

    public function test_approval_queue_can_be_filtered_and_paginated(): void
    {
        $adminRole = Role::create(['name' => 'Admin', 'slug' => 'admin']);
        $vendorRole = Role::create(['name' => 'Vendor', 'slug' => 'vendor']);
        $admin = User::factory()->create(['role_id' => $adminRole->id]);

        foreach (range(1, 3) as $index) {
            $owner = User::factory()->create(['role_id' => $vendorRole->id]);
            Vendor::factory()->create([
                'user_id' => $owner->id,
                'status' => 'pending',
                'phone' => '081234567'.$index,
                'created_at' => now()->subHours(4 - $index),
            ]);
        }

        $this->actingAs($admin)
            ->getJson('/api/admin/dashboard?approval_type=vendor&approval_page=2&approval_per_page=2')
            ->assertOk()
            ->assertJsonCount(1, 'approval_queue.data')
            ->assertJsonPath('approval_queue.data.0.type', 'vendor')
            ->assertJsonPath('approval_queue.meta.current_page', 2)
            ->assertJsonPath('approval_queue.meta.per_page', 2)
            ->assertJsonPath('approval_queue.meta.total', 3)
            ->assertJsonPath('approval_queue.meta.last_page', 2)
            ->assertJsonPath('approval_queue.meta.has_more', false)
            ->assertJsonPath('approval_queue.meta.type', 'vendor');
    }

    public function test_approving_items_immediately_reduces_dashboard_counts_and_queue(): void
    {
        $adminRole = Role::create(['name' => 'Admin', 'slug' => 'admin']);
        $vendorRole = Role::create(['name' => 'Vendor', 'slug' => 'vendor']);
        $admin = User::factory()->create(['role_id' => $adminRole->id]);
        $owner = User::factory()->create(['role_id' => $vendorRole->id]);
        $vendor = Vendor::factory()->create([
            'user_id' => $owner->id,
            'status' => 'pending',
            'phone' => '0812345678',
        ]);
        $category = Category::factory()->create();
        $food = Food::factory()->create(['category_id' => $category->id]);
        $menu = VendorMenu::factory()->create([
            'vendor_id' => $vendor->id,
            'food_id' => $food->id,
            'approval_status' => 'pending',
            'cook_time_minutes' => 10,
        ]);

        $this->actingAs($admin)
            ->patchJson("/api/admin/vendors/{$vendor->id}/status", ['status' => 'approved'])
            ->assertOk();
        $this->patchJson("/api/admin/menus/{$menu->id}/status", ['status' => 'approved'])
            ->assertOk();

        $this->getJson('/api/admin/dashboard')
            ->assertOk()
            ->assertJsonPath('summary.pending_vendors_count', 0)
            ->assertJsonPath('summary.pending_menus_count', 0)
            ->assertJsonPath('approval_queue.meta.total', 0)
            ->assertJsonCount(0, 'approval_queue.data');
    }
}
