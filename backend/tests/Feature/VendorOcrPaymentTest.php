<?php

namespace Tests\Feature;

use App\Models\Food;
use App\Models\Notification;
use App\Models\NotificationOutbox;
use App\Models\Order;
use App\Models\Payment;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\CartService;
use App\Services\CheckoutService;
use App\Services\NotificationService;
use App\Services\OrderFulfillmentService;
use App\Services\Payments\LocalSlipOcr;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class VendorOcrPaymentTest extends TestCase
{
    use RefreshDatabase;

    private User $customer;

    private User $vendorUser;

    private Vendor $vendor;

    private VendorMenu $menu;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('local');
        Http::preventStrayRequests();
        config([
            'services.slip_verification.mode' => 'image_ocr',
            'services.transfer.account_name' => 'FoodCourtCare test',
            'services.transfer.account_number' => '1234567890',
            'services.transfer.bank_code' => '004',
        ]);
        $memberRole = Role::query()->create(['name' => 'Member', 'slug' => 'member']);
        $vendorRole = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $this->customer = User::factory()->create(['role_id' => $memberRole->id]);
        $this->vendorUser = User::factory()->create(['role_id' => $vendorRole->id]);
        $this->vendor = Vendor::query()->create([
            'user_id' => $this->vendorUser->id,
            'name' => 'ร้านทดสอบรับโอน',
            'slug' => 'transfer-test-vendor',
            'is_open' => true,
            'is_active' => true,
        ]);

        $food = Food::query()->create([
            'name' => 'ข้าวทดสอบ',
            'slug' => 'transfer-test-food',
        ]);
        $this->menu = VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'price' => 80,
            'cook_time_minutes' => 5,
            'is_available' => true,
            'stock' => 20,
        ]);

    }

    private function checkout()
    {
        app(CartService::class)->addToCart($this->customer, $this->menu->id, 1, null, []);

        return app(CheckoutService::class)->createSession($this->customer);
    }

    public function test_split_snapshot_rejection_retry_and_idempotent_fulfillment(): void
    {
        $accounts = ['payment_account_name' => 'Test Receiver', 'payment_account_number' => '1234567890', 'payment_bank_code' => '004', 'payment_qr' => 'payment-qr/default_vendor_payment_qr.jpg'];
        $this->vendor->update($accounts);
        $second = Vendor::factory()->create(array_merge($accounts, ['is_open' => true, 'is_active' => true]));
        $menu = VendorMenu::factory()->create(['vendor_id' => $second->id, 'price' => 50, 'stock' => 20, 'is_available' => true]);
        app(CartService::class)->addToCart($this->customer, $menu->id, 1, null, []);
        $session = $this->checkout();
        $request = ['checkout_session_uuid' => $session->uuid, 'provider' => 'bank_transfer'];
        $response = $this->actingAs($this->customer)->postJson('/api/payments/create', $request)->assertCreated()->assertJsonCount(2, 'data.payments');
        $payments = Payment::where('checkout_session_id', $session->id)->orderBy('vendor_id')->get();
        $a = $payments->firstWhere('vendor_id', $this->vendor->id);
        $b = $payments->firstWhere('vendor_id', $second->id);
        $this->assertEquals(80, $a->amount);
        $this->assertEquals(50, $b->amount);
        $this->assertDatabaseCount('orders', 0);
        $this->vendor->update(['payment_account_number' => '9999999999', 'payment_qr' => 'new-qr.jpg']);
        $this->actingAs($this->customer)->postJson('/api/payments/create', $request)->assertCreated();
        $this->assertDatabaseCount('payments', 2);
        $this->assertSame('1234567890', $a->fresh()->raw_payload['receiver']['account_number']);
        $this->assertSame($accounts['payment_qr'], $a->fresh()->raw_payload['receiver']['qr_path']);
        $text = fn ($amount, $ref) => "TEST FIXTURE\n".now()->timezone('Asia/Bangkok')->format('d/m/Y H:i')."\nRecipient: Test Receiver\nKASIKORN BANK\n123-4-56789-0\nAmount: ".$amount.".00 THB\nReference: ".$ref;
        $this->mock(LocalSlipOcr::class, function ($mock) use ($text) {
            $mock->shouldReceive('read')->andReturn(
                ['text' => $text(80, 'TEST-REF-0001'), 'confidence' => 95],
                ['text' => $text(80, 'TEST-REF-0002'), 'confidence' => 95],
                ['text' => $text(50, 'TEST-REF-0001'), 'confidence' => 95],
                ['text' => $text(50, 'TEST-REF-0099'), 'confidence' => 95],
                ['text' => $text(50, 'TEST-REF-0003'), 'confidence' => 95]
            );
        });
        $upload = function ($payment, $suffix) {
            return $this->actingAs($this->customer)->postJson("/api/payments/{$payment->id}/slip", [
                'slip' => UploadedFile::fake()->createWithContent('slip.png', base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=').$suffix),
            ]);
        };
        $upload($a, 'a')->assertOk()->assertJsonPath('data.status', 'paid')->assertJsonPath('data.bank_verified', false);
        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseCount('kitchen_tickets', 1);
        $this->assertSame('pending', $b->fresh()->status);
        $this->assertDatabaseHas('notification_outbox', ['user_id' => $this->vendorUser->id, 'type' => 'order.vendor_new']);
        $this->assertDatabaseMissing('notification_outbox', ['user_id' => $second->user_id]);
        $upload($b, 'wrong-amount')->assertUnprocessable();
        $upload($b, 'duplicate-reference')->assertUnprocessable();
        $upload($b, 'a')->assertUnprocessable();
        $this->assertDatabaseCount('orders', 1);
        $this->assertSame(3, NotificationOutbox::where('user_id', $this->customer->id)->where('type', 'payment.slip_failed')->count());
        $this->assertDatabaseMissing('notification_outbox', ['user_id' => $second->user_id]);
        $upload($b, 'valid-b')->assertOk()->assertJsonPath('data.status', 'paid');
        $upload($a, 'retry')->assertOk();
        $this->assertDatabaseCount('orders', 2);
        $this->assertDatabaseCount('kitchen_tickets', 2);
        $this->assertEquals(80, Order::where('vendor_id', $this->vendor->id)->firstOrFail()->total);
        $this->assertEquals(50, Order::where('vendor_id', $second->id)->firstOrFail()->total);
        Http::assertNothingSent();
        $own = Order::where('vendor_id', $this->vendor->id)->firstOrFail();
        $other = Order::where('vendor_id', $second->id)->firstOrFail();
        $this->actingAs($this->vendorUser)->getJson("/api/vendor/orders/{$own->id}/payment-proof")->assertOk()->assertJsonPath('data.bank_verified', false);
        $this->actingAs($this->vendorUser)->get("/api/vendor/orders/{$own->id}/payment-slip")->assertOk();
        $this->actingAs($this->vendorUser)->getJson("/api/vendor/orders/{$other->id}/payment-proof")->assertNotFound();
        $this->assertSame(2, NotificationOutbox::where('type', 'order.vendor_new')->count());
        $fulfillment = app(OrderFulfillmentService::class);
        foreach (['accepted', 'preparing', 'ready', 'completed'] as $status) {
            $fulfillment->changeStatus($own->refresh(), $status, 'vendor', $this->vendorUser->id);
            $fulfillment->changeStatus($own->refresh(), $status, 'vendor', $this->vendorUser->id);
        }
        $fulfillment->changeStatus($other, 'cancelled', 'user', $this->customer->id);
        $this->assertSame(7, NotificationOutbox::where('user_id', $this->customer->id)->where('type', 'order.status_changed')->count());
        $this->assertDatabaseHas('notification_outbox', ['user_id' => $second->user_id, 'type' => 'order.vendor_cancelled']);
        $before = NotificationOutbox::count();
        DB::beginTransaction();
        app(NotificationService::class)->enqueue($this->customer, 'rollback-phase3', 'order.test', 'test', 'test');
        DB::rollBack();
        $this->assertSame($before, NotificationOutbox::count());
        $this->artisan('notifications:deliver')->assertSuccessful();
        $this->artisan('notifications:deliver')->assertSuccessful();
        $this->assertDatabaseCount('notifications', $before);
        foreach (Notification::where('user_id', $this->vendorUser->id)->get() as $notification) {
            $this->assertSame($own->id, $notification->data['order_id']);
            $this->assertArrayNotHasKey('slip_path', $notification->data);
        }
    }
}
