<?php

namespace Tests\Feature;

use App\Models\Notification;
use App\Models\NotificationOutbox;
use App\Models\Order;
use App\Models\OrderNotification;
use App\Models\User;
use App\Services\NotificationService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use RuntimeException;
use Tests\TestCase;

class NotificationFoundationTest extends TestCase
{
    use RefreshDatabase;

    public function test_unread_pagination_count_and_read_all_are_scoped(): void
    {
        $a = User::factory()->create();
        $b = User::factory()->create();
        foreach (range(1, 23) as $i) {
            Notification::create(['user_id' => $a->id, 'type' => 'test', 'title' => "Item $i", 'message' => 'Body']);
        }
        $other = Notification::create(['user_id' => $b->id, 'type' => 'test', 'title' => 'Private', 'message' => 'Other']);
        $this->actingAs($a)->getJson('/api/notifications?unread=1')->assertOk()
            ->assertJsonCount(20, 'data')->assertJsonPath('unread_count', 23);
        $this->getJson('/api/notifications?page=2')->assertJsonCount(3, 'data');
        $this->getJson('/api/notifications/unread-count')->assertJsonPath('unread_count', 23);
        $this->putJson('/api/notifications/read-all')->assertOk()->assertJsonPath('updated_count', 23);
        $this->putJson('/api/notifications/read-all')->assertJsonPath('updated_count', 0);
        $this->getJson('/api/notifications?unread=1')->assertJsonCount(0, 'data');
        $this->getJson('/api/notifications/unread-count')->assertJsonPath('unread_count', 0);
        $this->assertNull($other->fresh()->read_at);
        $this->getJson('/api/notifications?per_page=1000')->assertUnprocessable();
    }

    public function test_inbox_and_read_are_scoped_and_read_timestamp_is_idempotent(): void
    {
        $a = User::factory()->create();
        $b = User::factory()->create();
        $service = app(NotificationService::class);
        foreach ([$a, $b] as $user) {
            $service->enqueue($user, 'same-event', 'test', 'Title', 'Body');
        }
        $this->artisan('notifications:deliver')->assertSuccessful();
        $own = Notification::where('user_id', $a->id)->firstOrFail();
        $other = Notification::where('user_id', $b->id)->firstOrFail();
        $this->getJson('/api/notifications')->assertUnauthorized();
        $this->actingAs($a)->getJson('/api/notifications')->assertOk()->assertJsonCount(1, 'data');
        $this->putJson("/api/notifications/{$other->id}/read")->assertNotFound();
        $this->assertNull($other->fresh()->read_at);
        $this->putJson("/api/notifications/{$own->id}/read")->assertOk();
        $read = $own->fresh()->read_at->toISOString();
        $this->travel(1)->minutes();
        $this->putJson("/api/notifications/{$own->id}/read")->assertOk();
        $this->assertSame($read, $own->fresh()->read_at->toISOString());
    }

    public function test_order_adapter_deduplicates_and_exposes_legacy_messages_in_main_inbox(): void
    {
        $order = Order::factory()->create(['status' => 'paid']);
        $service = app(NotificationService::class);
        $first = $service->send($order, 'Paid', 'Confirmed');
        $second = $service->send($order, 'Paid', 'Confirmed');
        $this->assertSame($first->id, $second->id);
        $this->assertDatabaseCount('notifications', 0);
        $this->assertSame('pending', $first->status);
        $this->artisan('notifications:deliver')->assertSuccessful();
        $this->artisan('notifications:deliver --import-legacy')->assertSuccessful();
        $this->assertDatabaseCount('notifications', 1);
        $this->assertSame('sent', $first->fresh()->status);
        $this->actingAs($order->user)->getJson('/api/notifications')
            ->assertOk()->assertJsonPath('data.0.data.order_id', $order->id);
    }

    public function test_rolled_back_event_is_never_delivered(): void
    {
        $user = User::factory()->create();
        DB::beginTransaction();
        app(NotificationService::class)->enqueue($user, 'rollback', 'test', 'Title', 'Body');
        DB::rollBack();
        $this->artisan('notifications:deliver')->assertSuccessful();
        $this->assertDatabaseCount('notification_outbox', 0);
        $this->assertDatabaseCount('notifications', 0);
    }

    public function test_delivery_failure_retries_without_changing_order_or_duplicating_partial_write(): void
    {
        $order = Order::factory()->create(['status' => 'paid']);
        app(NotificationService::class)->send($order, 'Paid', 'Confirmed');
        $event = NotificationOutbox::firstOrFail();
        $broken = new class extends NotificationService
        {
            protected function writeInbox(NotificationOutbox $event): void
            {
                parent::writeInbox($event);
                throw new RuntimeException('Simulated delivery failure');
            }
        };
        $this->assertFalse($broken->deliver($event->id));
        $this->assertSame('paid', $order->fresh()->status);
        $this->assertDatabaseCount('notifications', 0);
        $this->assertSame('failed', $event->fresh()->status);
        $this->assertSame(1, $event->fresh()->attempts);
        $this->assertFalse(app(NotificationService::class)->deliver($event->id));
        $this->travel(31)->seconds();
        $this->assertTrue(app(NotificationService::class)->deliver($event->id));
        $this->assertTrue(app(NotificationService::class)->deliver($event->id));
        $this->assertDatabaseCount('notifications', 1);
        $this->assertSame(2, $event->fresh()->attempts);
    }

    public function test_legacy_import_preserves_read_state_and_is_repeatable(): void
    {
        $order = Order::factory()->create();
        $readAt = now()->subDay()->startOfSecond();
        OrderNotification::create([
            'order_id' => $order->id, 'user_id' => $order->user_id,
            'channel' => 'in_app', 'title' => 'Old', 'body' => 'History',
            'status' => 'read', 'read_at' => $readAt,
        ]);
        $this->artisan('notifications:deliver --import-legacy')->assertSuccessful();
        $this->artisan('notifications:deliver --import-legacy')->assertSuccessful();
        $this->assertDatabaseCount('notifications', 1);
        $this->assertTrue(Notification::first()->read_at->equalTo($readAt));
    }

    public function test_exhausted_delivery_waits_for_explicit_retry(): void
    {
        $user = User::factory()->create();
        $event = app(NotificationService::class)->enqueue($user, 'exhausted', 'test', 'Title', 'Body');
        $event->update(['status' => 'failed', 'attempts' => 5]);
        $this->artisan('notifications:deliver')->assertSuccessful();
        $this->assertDatabaseCount('notifications', 0);
        $this->artisan('notifications:deliver --retry-failed')->assertSuccessful();
        $this->assertDatabaseCount('notifications', 1);
        $this->assertSame('delivered', $event->fresh()->status);
    }
}
