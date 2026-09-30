<?php

namespace Tests\Feature;

use App\Models\NotificationOutbox;
use App\Models\Order;
use App\Models\Review;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RestaurantReviewTest extends TestCase
{
    use RefreshDatabase;

    private User $customer;

    private User $otherCustomer;

    private User $vendorOwner;

    private Vendor $vendor;

    protected function setUp(): void
    {
        parent::setUp();

        $memberRole = Role::create(['name' => 'Member', 'slug' => 'member']);
        $vendorRole = Role::create(['name' => 'Vendor', 'slug' => 'vendor']);

        $this->customer = User::factory()->create(['role_id' => $memberRole->id]);
        $this->otherCustomer = User::factory()->create(['role_id' => $memberRole->id]);
        $this->vendorOwner = User::factory()->create(['role_id' => $vendorRole->id]);
        $this->vendor = Vendor::factory()->create([
            'user_id' => $this->vendorOwner->id,
            'rating' => 0,
        ]);
    }

    public function test_customer_can_review_completed_order_once_and_rating_is_recalculated(): void
    {
        $order = $this->orderFor($this->customer, 'completed');

        $this->actingAs($this->customer)
            ->postJson("/api/orders/{$order->id}/review", [
                'rating' => 5,
                'comment' => 'อาหารอร่อยและได้รับรวดเร็ว',
            ])
            ->assertCreated()
            ->assertJsonPath('data.order_id', $order->id)
            ->assertJsonPath('data.rating', 5);

        $this->assertSame('5.00', $this->vendor->fresh()->rating);
        $this->actingAs($this->customer)
            ->postJson("/api/orders/{$order->id}/review", ['rating' => 4])
            ->assertUnprocessable();

        $this->getJson("/api/orders/{$order->id}/review")
            ->assertOk()
            ->assertJsonPath('data.comment', 'อาหารอร่อยและได้รับรวดเร็ว');

        $this->getJson("/api/vendors/{$this->vendor->id}/reviews")
            ->assertOk()
            ->assertJsonPath('summary.average', 5)
            ->assertJsonPath('summary.count', 1)
            ->assertJsonPath('summary.breakdown.5', 1);
    }

    public function test_review_requires_completed_order_and_order_owner(): void
    {
        $order = $this->orderFor($this->customer, 'ready');

        $this->actingAs($this->customer)
            ->postJson("/api/orders/{$order->id}/review", ['rating' => 5])
            ->assertUnprocessable();

        $order->update(['status' => 'completed', 'completed_at' => now()]);
        $this->actingAs($this->otherCustomer)
            ->postJson("/api/orders/{$order->id}/review", ['rating' => 5])
            ->assertForbidden();
    }

    public function test_only_owner_can_edit_or_soft_delete_review(): void
    {
        $order = $this->orderFor($this->customer, 'completed');
        $review = Review::create([
            'user_id' => $this->customer->id,
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'rating' => 5,
            'comment' => 'ดีมาก',
        ]);

        $this->actingAs($this->otherCustomer)
            ->putJson("/api/reviews/{$review->id}", ['rating' => 1])
            ->assertForbidden();
        $this->deleteJson("/api/reviews/{$review->id}")->assertForbidden();

        $this->actingAs($this->customer)
            ->putJson("/api/reviews/{$review->id}", ['rating' => 3, 'comment' => 'ใช้ได้'])
            ->assertOk()
            ->assertJsonPath('data.rating', 3)
            ->assertJsonPath('data.is_edited', true);
        $this->assertNotNull($review->fresh()->edited_at);
        $this->assertSame('3.00', $this->vendor->fresh()->rating);

        $this->deleteJson("/api/reviews/{$review->id}")->assertNoContent();
        $this->assertSoftDeleted('reviews', ['id' => $review->id]);
        $this->assertSame('0.00', $this->vendor->fresh()->rating);
    }

    public function test_deleted_review_is_restored_for_the_same_vendor_instead_of_duplicated(): void
    {
        $order = $this->orderFor($this->customer, 'completed');
        $review = Review::create([
            'user_id' => $this->customer->id,
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'rating' => 2,
            'comment' => 'รีวิวเดิม',
            'edited_at' => now(),
            'vendor_reply' => 'คำตอบเก่า',
            'vendor_replied_at' => now(),
            'vendor_replied_by' => $this->vendorOwner->id,
            'moderation_status' => 'hidden',
            'moderation_note' => 'เหตุผลเก่า',
            'moderated_at' => now(),
            'moderated_by' => $this->vendorOwner->id,
        ]);

        $this->actingAs($this->customer)
            ->deleteJson("/api/reviews/{$review->id}")
            ->assertNoContent();

        $newOrder = $this->orderFor($this->customer, 'completed');
        $this->postJson("/api/orders/{$newOrder->id}/review", [
            'rating' => 5,
            'comment' => 'กลับมารีวิวใหม่',
        ])
            ->assertCreated()
            ->assertJsonPath('data.id', $review->id)
            ->assertJsonPath('data.rating', 5)
            ->assertJsonPath('data.is_edited', false);

        $this->assertSame(1, Review::withTrashed()
            ->where('user_id', $this->customer->id)
            ->where('vendor_id', $this->vendor->id)
            ->count());
        $this->assertDatabaseHas('reviews', [
            'id' => $review->id,
            'order_id' => $newOrder->id,
            'deleted_at' => null,
            'comment' => 'กลับมารีวิวใหม่',
            'edited_at' => null,
            'vendor_reply' => null,
            'moderation_status' => 'published',
            'moderation_note' => null,
        ]);
    }

    public function test_customer_cannot_create_a_second_review_for_the_same_vendor(): void
    {
        $firstOrder = $this->orderFor($this->customer, 'completed');
        $secondOrder = $this->orderFor($this->customer, 'completed');

        $this->actingAs($this->customer)
            ->postJson("/api/orders/{$firstOrder->id}/review", ['rating' => 4])
            ->assertCreated();
        $this->postJson("/api/orders/{$secondOrder->id}/review", ['rating' => 5])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('order');

        $this->assertDatabaseCount('reviews', 1);
        $this->assertSame('4.00', $this->vendor->fresh()->rating);
    }

    public function test_vendor_resources_use_the_live_published_review_average(): void
    {
        $reviewers = [
            $this->customer,
            User::factory()->create(['role_id' => $this->customer->role_id]),
        ];
        foreach ([4, 2] as $index => $rating) {
            $reviewer = $reviewers[$index];
            $order = $this->orderFor($reviewer, 'completed');
            Review::create([
                'user_id' => $reviewer->id,
                'order_id' => $order->id,
                'vendor_id' => $this->vendor->id,
                'rating' => $rating,
            ]);
        }
        $hiddenOrder = $this->orderFor($this->otherCustomer, 'completed');
        Review::create([
            'user_id' => $this->otherCustomer->id,
            'order_id' => $hiddenOrder->id,
            'vendor_id' => $this->vendor->id,
            'rating' => 5,
            'moderation_status' => 'hidden',
        ]);
        $this->vendor->update(['rating' => 4.5]);

        $this->getJson("/api/vendors/{$this->vendor->id}")
            ->assertOk()
            ->assertJsonPath('data.rating', 3)
            ->assertJsonPath('data.reviews_count', 2);

        $adminRole = Role::create(['name' => 'Admin', 'slug' => 'admin']);
        $admin = User::factory()->create(['role_id' => $adminRole->id]);
        $this->actingAs($admin)
            ->getJson('/api/admin/vendors')
            ->assertOk()
            ->assertJsonPath('data.0.rating', 3)
            ->assertJsonPath('data.0.reviews_count', 2);
    }

    public function test_customer_can_list_only_their_review_history(): void
    {
        $customerOrder = $this->orderFor($this->customer, 'completed');
        $otherOrder = $this->orderFor($this->otherCustomer, 'completed');
        $review = Review::create([
            'user_id' => $this->customer->id,
            'order_id' => $customerOrder->id,
            'vendor_id' => $this->vendor->id,
            'rating' => 4,
            'comment' => 'บริการดี',
            'edited_at' => now(),
        ]);
        Review::create([
            'user_id' => $this->otherCustomer->id,
            'order_id' => $otherOrder->id,
            'vendor_id' => $this->vendor->id,
            'rating' => 2,
        ]);

        $this->actingAs($this->customer)
            ->getJson('/api/reviews')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $review->id)
            ->assertJsonPath('data.0.vendor.shop_name', $this->vendor->name)
            ->assertJsonPath('data.0.order.order_number', $customerOrder->order_number)
            ->assertJsonPath('data.0.is_edited', true);
    }

    public function test_completed_order_enqueues_review_notification(): void
    {
        $order = $this->orderFor($this->customer, 'ready');

        $this->actingAs($this->vendorOwner)
            ->patchJson("/api/vendor/orders/{$order->id}/complete")
            ->assertOk();

        $notice = NotificationOutbox::query()
            ->where('user_id', $this->customer->id)
            ->where('type', 'review.requested')
            ->first();

        $this->assertNotNull($notice);
        $this->assertSame($order->id, $notice->data['order_id']);
    }

    public function test_vendor_can_list_and_manage_responses_only_for_own_reviews(): void
    {
        $order = $this->orderFor($this->customer, 'completed');
        $review = Review::create([
            'user_id' => $this->customer->id,
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'rating' => 4,
            'comment' => 'อาหารอร่อย',
        ]);

        $this->actingAs($this->vendorOwner)
            ->getJson('/api/vendor/reviews')
            ->assertOk()
            ->assertJsonPath('summary.count', 1)
            ->assertJsonPath('summary.awaiting_reply', 1)
            ->assertJsonPath('data.0.order.order_number', $order->order_number);

        $this->putJson("/api/vendor/reviews/{$review->id}/response", [
            'vendor_reply' => 'ขอบคุณที่อุดหนุนร้านครับ',
        ])
            ->assertOk()
            ->assertJsonPath('data.vendor_reply', 'ขอบคุณที่อุดหนุนร้านครับ');

        $this->getJson("/api/vendors/{$this->vendor->id}/reviews")
            ->assertOk()
            ->assertJsonPath('data.0.vendor_reply', 'ขอบคุณที่อุดหนุนร้านครับ');
        $this->assertDatabaseHas('notification_outbox', [
            'user_id' => $this->customer->id,
            'type' => 'review.replied',
        ]);

        $otherVendorOwner = User::factory()->create([
            'role_id' => Role::where('slug', 'vendor')->value('id'),
        ]);
        Vendor::factory()->create(['user_id' => $otherVendorOwner->id]);
        $this->actingAs($otherVendorOwner)
            ->putJson("/api/vendor/reviews/{$review->id}/response", [
                'vendor_reply' => 'ไม่มีสิทธิ์ตอบ',
            ])
            ->assertForbidden();

        $this->actingAs($this->vendorOwner)
            ->deleteJson("/api/vendor/reviews/{$review->id}/response")
            ->assertNoContent();
        $this->assertDatabaseHas('reviews', [
            'id' => $review->id,
            'vendor_reply' => null,
            'vendor_replied_at' => null,
            'vendor_replied_by' => null,
        ]);
    }

    public function test_admin_can_moderate_soft_delete_and_restore_reviews(): void
    {
        $adminRole = Role::create(['name' => 'Admin', 'slug' => 'admin']);
        $admin = User::factory()->create(['role_id' => $adminRole->id]);
        $order = $this->orderFor($this->customer, 'completed');
        $review = Review::create([
            'user_id' => $this->customer->id,
            'order_id' => $order->id,
            'vendor_id' => $this->vendor->id,
            'rating' => 5,
            'comment' => 'รีวิวสำหรับตรวจสอบ',
        ]);

        $this->actingAs($this->customer)
            ->getJson('/api/admin/reviews')
            ->assertForbidden();

        $this->actingAs($admin)
            ->getJson('/api/admin/reviews')
            ->assertOk()
            ->assertJsonPath('summary.total', 1)
            ->assertJsonPath('summary.published', 1)
            ->assertJsonPath('data.0.moderation_status', 'published');

        $this->patchJson("/api/admin/reviews/{$review->id}/moderation", [
            'status' => 'hidden',
            'note' => 'เนื้อหาไม่เหมาะสม',
        ])
            ->assertOk()
            ->assertJsonPath('data.moderation_status', 'hidden');
        $this->assertSame('0.00', $this->vendor->fresh()->rating);
        $this->getJson("/api/vendors/{$this->vendor->id}/reviews")
            ->assertOk()
            ->assertJsonPath('summary.count', 0);
        $this->getJson('/api/analytics/reviews')
            ->assertOk()
            ->assertJsonPath('data.total_reviews', 0)
            ->assertJsonPath('data.hidden_reviews', 1);

        $this->patchJson("/api/admin/reviews/{$review->id}/moderation", [
            'status' => 'published',
        ])->assertOk();
        $this->assertSame('5.00', $this->vendor->fresh()->rating);
        $this->getJson('/api/analytics/reviews')
            ->assertOk()
            ->assertJsonPath('data.total_reviews', 1)
            ->assertJsonPath('data.average_rating', 5);

        $this->deleteJson("/api/admin/reviews/{$review->id}")
            ->assertNoContent();
        $this->assertSoftDeleted('reviews', ['id' => $review->id]);
        $this->assertSame('0.00', $this->vendor->fresh()->rating);
        $this->getJson('/api/admin/reviews?status=deleted')
            ->assertOk()
            ->assertJsonPath('summary.deleted', 1)
            ->assertJsonPath('data.0.id', $review->id);

        $this->patchJson("/api/admin/reviews/{$review->id}/restore")
            ->assertOk();
        $this->assertDatabaseHas('reviews', [
            'id' => $review->id,
            'deleted_at' => null,
        ]);
        $this->assertSame('5.00', $this->vendor->fresh()->rating);
    }

    private function orderFor(User $customer, string $status): Order
    {
        return Order::factory()->create([
            'user_id' => $customer->id,
            'vendor_id' => $this->vendor->id,
            'status' => $status,
            'completed_at' => $status === 'completed' ? now() : null,
        ]);
    }
}
