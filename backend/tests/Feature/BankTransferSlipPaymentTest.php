<?php

namespace Tests\Feature;

use App\Models\Food;
use App\Models\Order;
use App\Models\Payment;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\CartService;
use App\Services\CheckoutService;
use App\Services\KitchenService;
use App\Services\Payments\EasySlipVerificationProvider;
use App\Services\Payments\SlipVerificationProviderInterface;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class BankTransferSlipPaymentTest extends TestCase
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
            'services.slip_verification.mode' => 'bank_api',
            'services.easyslip.api_key' => 'test-only-key',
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

    private function payment(): Payment
    {
        $session = $this->checkout();
        $response = $this->actingAs($this->customer)->postJson('/api/payments/create', [
            'checkout_session_uuid' => $session->uuid, 'provider' => 'bank_transfer',
        ])->assertCreated()->assertJsonCount(1, 'data.payments')
            ->assertJsonPath('data.payments.0.receiver.name', 'FoodCourtCare')
            ->assertJsonPath('data.payments.0.receiver.payment_qr_url', 'http://localhost/api/payment-qr/default');

        return Payment::findOrFail($response->json('data.payments.0.id'));
    }

    private function responseData(array $overrides = []): array
    {
        $data = [
            'success' => true,
            'data' => [
                'isDuplicate' => false,
                'isAmountMatched' => true,
                'amountInSlip' => 80,
                'matchedAccount' => ['bankNumber' => '123-4-56789-0', 'bank' => ['code' => '004']],
                'rawSlip' => [
                    'transRef' => 'BANK-TEST-0001',
                    'date' => now()->setTimezone('Asia/Bangkok')->toIso8601String(),
                    'amount' => ['amount' => 80, 'local' => ['currency' => 'THB']],
                    'receiver' => ['account' => ['name' => ['th' => 'FoodCourtCare test']]],
                ],
            ],
        ];
        foreach ($overrides as $key => $value) {
            data_set($data, $key, $value);
        }

        return $data;
    }

    private function upload(Payment $payment, string $suffix = '')
    {
        return $this->actingAs($this->customer)->postJson("/api/payments/{$payment->id}/slip", [
            'slip' => UploadedFile::fake()->createWithContent('slip.png', base64_decode(
                'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='
            ).$suffix),
        ]);
    }

    public function test_one_central_payment_creates_all_vendor_orders_only_after_verification(): void
    {
        $secondVendor = Vendor::factory()->create(['is_open' => true, 'is_active' => true]);
        $secondMenu = VendorMenu::factory()->create(['vendor_id' => $secondVendor->id, 'price' => 50, 'is_available' => true, 'stock' => 20]);
        app(CartService::class)->addToCart($this->customer, $secondMenu->id, 1, null, []);
        $payment = $this->payment();
        $this->assertNull($payment->vendor_id);
        $this->assertEquals(130, $payment->amount);
        $this->assertDatabaseCount('orders', 0);
        $this->assertDatabaseCount('kitchen_tickets', 0);

        // Changing config/prices after checkout must not change the charged amount/receiver.
        config(['services.transfer.account_number' => '9999999999']);
        $secondMenu->update(['price' => 200]);
        Http::fake(['api.easyslip.com/*' => Http::response($this->responseData(['data.amountInSlip' => 130]))]);
        $this->upload($payment)->assertOk()->assertJsonPath('data.status', 'paid')->assertJsonCount(2, 'data.order_ids');
        $this->assertEquals(130, $payment->orders()->sum('total'));
        $this->assertDatabaseCount('orders', 2);
        $this->assertDatabaseCount('kitchen_tickets', 2);
        $this->assertDatabaseCount('order_notifications', 2);
        $this->assertDatabaseCount('payment_slip_claims', 1);
        Http::assertSent(function ($request) {
            $parts = collect($request->data())->keyBy('name');

            return data_get($parts, 'matchAccount.contents') === 'true'
                && data_get($parts, 'checkDuplicate.contents') === 'true'
                && data_get($parts, 'matchAmount.contents') === '130';
        });

        $order = $payment->orders()->where('vendor_id', $this->vendor->id)->firstOrFail();
        $attempt = $payment->verificationAttempts()->where('status', 'verified')->firstOrFail();
        $this->assertLessThan(30, abs(now()->diffInSeconds($attempt->transferred_at)));
        Storage::disk('local')->assertExists($attempt->slip_path);
        $this->actingAs($this->vendorUser)->getJson("/api/vendor/orders/{$order->id}/payment-proof")
            ->assertOk()->assertJsonPath('data.payment_scope', 'central')->assertJsonPath('data.transaction_reference', 'BANK-TEST-0001');
        $this->actingAs($this->vendorUser)->get("/api/vendor/orders/{$order->id}/payment-slip")->assertOk();
        $otherOrder = $payment->orders()->where('vendor_id', $secondVendor->id)->firstOrFail();
        $this->actingAs($this->vendorUser)->get("/api/vendor/orders/{$otherOrder->id}/payment-slip")->assertNotFound();
        $this->actingAs($this->customer)->getJson("/api/vendor/orders/{$order->id}/payment-slip")->assertForbidden();

        $this->upload($payment->refresh())->assertOk();
        $this->assertDatabaseCount('orders', 2);
        Http::assertSentCount(1);
    }

    public function test_every_verification_condition_fails_closed_and_allows_a_new_slip(): void
    {
        $payment = $this->payment();
        $cases = [
            ['success' => false],
            ['data.isDuplicate' => true],
            ['data.amountInSlip' => 79],
            ['data.matchedAccount.bankNumber' => '9999999999'],
            ['data.matchedAccount.bank.code' => '002'],
            ['data.matchedAccount' => null],
            ['data.rawSlip.transRef' => ''],
            ['data.rawSlip.date' => now()->subDay()->toIso8601String()],
            ['data.rawSlip.date' => now()->addDay()->toIso8601String()],
            ['data.rawSlip.date' => null],
            ['data.rawSlip.amount.local.currency' => 'USD'],
            ['data.rawSlip.amount.local.currency' => null],
        ];
        $sequence = Http::sequence();
        foreach ($cases as $case) {
            $sequence->push($this->responseData($case));
        }
        $sequence->push($this->responseData());
        Http::fake(['api.easyslip.com/*' => $sequence]);
        foreach ($cases as $index => $case) {
            $this->upload($payment, (string) $index)->assertUnprocessable();
            $this->assertSame('pending', $payment->refresh()->status);
            $this->assertDatabaseCount('orders', 0);
            $this->assertDatabaseCount('kitchen_tickets', 0);
            $this->assertDatabaseCount('payment_slip_claims', 0);
        }
        $this->upload($payment, 'valid')->assertOk();
        $this->assertDatabaseCount('orders', 1);
    }

    public function test_duplicate_reference_is_rejected_even_with_different_image_and_provider_says_unused(): void
    {
        $first = $this->payment();
        $second = $this->payment();
        Http::fake(['api.easyslip.com/*' => Http::response($this->responseData())]);
        $this->upload($first)->assertOk();
        $this->upload($second, 'different image bytes')->assertUnprocessable();
        $this->assertSame('pending', $second->refresh()->status);
        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseCount('payment_slip_claims', 1);
    }

    public function test_provider_failure_does_not_create_order_and_retry_succeeds(): void
    {
        $payment = $this->payment();
        Http::fake(['api.easyslip.com/*' => Http::sequence()->push([], 503)->push($this->responseData())]);
        $this->upload($payment)->assertStatus(503);
        $this->assertDatabaseCount('orders', 0);
        $this->assertSame('pending', $payment->refresh()->status);
        $this->upload($payment)->assertOk();
    }

    public function test_fulfillment_failure_rolls_back_paid_order_and_reuses_validated_slip_without_provider_call(): void
    {
        $payment = $this->payment();
        Http::fake(['api.easyslip.com/*' => Http::response($this->responseData())]);
        $this->mock(KitchenService::class)->shouldReceive('createTicketsFromOrder')->once()->andThrow(new \RuntimeException('test kitchen failure'));
        $this->upload($payment)->assertStatus(503);
        $this->assertSame('pending', $payment->refresh()->status);
        $this->assertDatabaseCount('orders', 0);
        $this->assertDatabaseCount('queues', 0);
        $this->assertDatabaseCount('order_notifications', 0);
        $this->assertDatabaseHas('payment_verification_attempts', ['payment_id' => $payment->id, 'status' => 'validated']);
        $this->assertDatabaseCount('payment_slip_claims', 1);
        $this->app->forgetInstance(KitchenService::class);
        $this->upload($payment)->assertOk()->assertJsonPath('data.status', 'paid');
        Http::assertSentCount(1);
        $this->assertDatabaseCount('orders', 1);
    }

    public function test_creation_is_idempotent_and_has_no_mock_or_callback_bypass(): void
    {
        $payment = $this->payment();
        $this->actingAs($this->customer)->postJson('/api/payments/create', [
            'checkout_session_uuid' => $payment->checkoutSession->uuid, 'provider' => 'bank_transfer',
        ])->assertCreated()->assertJsonPath('data.payments.0.id', $payment->id);
        $this->postJson('/api/payments/callback', ['payment_id' => $payment->id, 'status' => 'paid'])->assertForbidden();
        $this->postJson('/api/payments', ['order_id' => 1, 'method' => 'bank_transfer', 'transaction_reference' => 'fake'])->assertStatus(410);
        $this->postJson('/api/payments/create', [
            'checkout_session_uuid' => $payment->checkoutSession->uuid, 'provider' => 'dummy',
        ])->assertUnprocessable();
        $this->getJson("/api/payments/{$payment->id}")->assertOk()->assertJsonPath('data.status', 'pending');
        $this->assertDatabaseCount('payments', 1);
        $this->assertDatabaseCount('orders', 0);
        Http::assertNothingSent();
    }

    public function test_missing_configuration_blocks_transfer_before_customer_is_asked_to_pay(): void
    {
        $session = $this->checkout();
        config(['services.easyslip.api_key' => null]);
        $this->actingAs($this->customer)->postJson('/api/payments/create', [
            'checkout_session_uuid' => $session->uuid, 'provider' => 'bank_transfer',
        ])->assertUnprocessable();
        $this->assertDatabaseCount('payments', 0);
        $this->assertDatabaseCount('orders', 0);
        $this->assertInstanceOf(EasySlipVerificationProvider::class, app(SlipVerificationProviderInterface::class));
    }

    public function test_queue_number_does_not_reuse_previous_days_unique_number(): void
    {
        $payment = $this->payment();
        $old = Order::factory()->create(['vendor_id' => $this->vendor->id]);
        $old->queue()->create(['vendor_id' => $this->vendor->id, 'queue_number' => 2, 'status' => 'served', 'estimated_wait_minutes' => 0]);
        Http::fake(['api.easyslip.com/*' => Http::response($this->responseData())]);
        $this->upload($payment)->assertOk();
        $this->assertSame(3, $payment->orders()->firstOrFail()->queue->queue_number);
    }

    public function test_other_customer_cannot_upload_or_read_payment(): void
    {
        $payment = $this->payment();
        $other = User::factory()->create(['role_id' => $this->customer->role_id]);
        $this->actingAs($other)->getJson("/api/payments/{$payment->id}")->assertForbidden();
        $this->postJson("/api/payments/{$payment->id}/slip", [])->assertForbidden();
        $this->postJson('/api/payments/create', [
            'checkout_session_uuid' => $payment->checkoutSession->uuid, 'provider' => 'bank_transfer',
        ])->assertForbidden();
        Http::assertNothingSent();
    }
}
