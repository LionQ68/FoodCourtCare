<?php

namespace Tests\Feature;

use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\CartService;
use App\Services\CheckoutService;
use App\Services\PaymentService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class VendorPaymentReviewTest extends TestCase
{
    use RefreshDatabase;

    public function test_store_review_is_required_scoped_retryable_and_atomic(): void
    {
        Storage::fake('local');
        $role = Role::firstOrCreate(['slug' => 'vendor'], ['name' => 'Vendor']);
        $customer = User::factory()->create();
        $aUser = User::factory()->create(['role_id' => $role->id]);
        $bUser = User::factory()->create(['role_id' => $role->id]);
        $accounts = ['payment_account_name' => 'Receiver', 'payment_account_number' => '1234567890', 'payment_bank_code' => '004', 'payment_qr' => 'payment-qr/default_vendor_payment_qr.jpg', 'is_active' => true, 'is_open' => true];
        $a = Vendor::factory()->create($accounts + ['user_id' => $aUser->id]);
        $b = Vendor::factory()->create($accounts + ['user_id' => $bUser->id]);
        foreach ([$a, $b] as $v) {
            $menu = VendorMenu::factory()->create(['vendor_id' => $v->id, 'price' => 50, 'stock' => 20, 'is_available' => true]);
            app(CartService::class)->addToCart($customer, $menu->id, 1, null, []);
        }
        $session = app(CheckoutService::class)->createSession($customer);
        $payments = app(PaymentService::class)->createTransferPayments($session->uuid);
        $pa = $payments->firstWhere('vendor_id', $a->id);
        $pb = $payments->firstWhere('vendor_id', $b->id);
        $laterMenu = VendorMenu::factory()->create([
            'vendor_id' => $a->id,
            'price' => 25,
            'stock' => 20,
            'is_available' => true,
        ]);
        app(CartService::class)->addToCart($customer, $laterMenu->id, 1, null, []);
        $file = fn ($suffix) => UploadedFile::fake()->createWithContent('slip.png', base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=').$suffix);
        $this->actingAs($customer)->postJson("/api/payments/{$pa->id}/slip", ['slip' => $file('a')])->assertOk()->assertJsonPath('data.status', 'pending')->assertJsonPath('data.review.status', 'pending');
        $this->actingAs($aUser)
            ->getJson('/api/notifications/unread-count')
            ->assertOk()
            ->assertJsonPath('unread_count', 1);
        $this->getJson('/api/notifications')
            ->assertOk()
            ->assertJsonPath('data.0.type', 'payment.vendor_review')
            ->assertJsonPath('data.0.data.customer_name', $customer->name)
            ->assertJsonPath('data.0.data.amount', 50)
            ->assertJsonPath('data.0.data.items.0.quantity', 1)
            ->assertJsonPath('data.0.data.items.0.name', $a->vendorMenus()->firstOrFail()->food->name);
        $attempt = data_get($pa->fresh()->raw_payload, 'review.attempt_id');
        $this->actingAs($customer)->postJson("/api/payments/{$pa->id}/slip", ['slip' => $file('retry')])->assertOk();
        $this->assertDatabaseCount('payment_verification_attempts', 1);
        $this->actingAs($aUser)
            ->getJson('/api/notifications/unread-count')
            ->assertOk()
            ->assertJsonPath('unread_count', 1);
        $this->assertDatabaseCount('orders', 0);
        $this->assertDatabaseCount('kitchen_tickets', 0);
        $a->update(['payment_account_number' => '9999999999']);
        $this->actingAs($bUser)->getJson('/api/vendor/payment-reviews')->assertJsonCount(0, 'data');
        $this->getJson("/api/vendor/payment-reviews/{$pa->id}/slip")->assertNotFound();
        $decision = ['attempt_id' => $attempt, 'approve' => true, 'note' => 'REF-0001'];
        $this->postJson("/api/vendor/payment-reviews/{$pa->id}/decision", $decision)->assertNotFound();
        $this->actingAs($aUser)->getJson('/api/vendor/payment-reviews')->assertJsonCount(1, 'data')->assertJsonPath('data.0.receiver.account_number', '1234567890');
        $this->get("/api/vendor/payment-reviews/{$pa->id}/slip")->assertOk();
        $this->postJson("/api/vendor/payment-reviews/{$pa->id}/decision", $decision + [])->assertOk()->assertJsonPath('data.status', 'paid');
        $this->postJson("/api/vendor/payment-reviews/{$pa->id}/decision", $decision)->assertOk();
        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseCount('kitchen_tickets', 1);
        $this->assertDatabaseCount('cart_items', 3);
        $this->assertSame('pending', $pb->fresh()->status);
        $this->actingAs($customer)->postJson("/api/payments/{$pb->id}/slip", ['slip' => $file('b')])->assertOk();
        $bAttempt = data_get($pb->fresh()->raw_payload, 'review.attempt_id');
        $this->actingAs($bUser)->postJson("/api/vendor/payment-reviews/{$pb->id}/decision", ['attempt_id' => $bAttempt, 'approve' => true, 'note' => 'REF-0001'])->assertUnprocessable();
        $this->assertSame('pending', $pb->fresh()->status);
        $this->postJson("/api/vendor/payment-reviews/{$pb->id}/decision", ['attempt_id' => $bAttempt, 'approve' => false])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('note');
        $this->postJson("/api/vendor/payment-reviews/{$pb->id}/decision", ['attempt_id' => $bAttempt, 'approve' => false, 'note' => 'ยอดเงินยังไม่เข้า'])->assertOk();
        $this->actingAs($customer)->postJson("/api/payments/{$pb->id}/slip", ['slip' => $file('b2')])->assertOk();
        $newAttempt = data_get($pb->fresh()->raw_payload, 'review.attempt_id');
        $this->actingAs($bUser)->postJson("/api/vendor/payment-reviews/{$pb->id}/decision", ['attempt_id' => $bAttempt, 'approve' => true, 'note' => 'REF-0002'])->assertStatus(409);
        $kitchen = app(\App\Services\KitchenService::class);
        $this->mock(\App\Services\KitchenService::class)->shouldReceive('createTicketsFromOrder')->once()->andThrow(new \RuntimeException('simulated kitchen failure'));
        try {
            app(\App\Services\Payments\VendorPaymentReviewService::class)->decide($pb->id, $bUser->id, $newAttempt, true, 'REF-0002');
            $this->fail('Expected fulfillment rollback');
        } catch (\RuntimeException $e) {
            $this->assertSame('simulated kitchen failure', $e->getMessage());
        }
        $this->app->instance(\App\Services\KitchenService::class, $kitchen);
        $this->assertSame('pending', $pb->fresh()->status);
        $this->assertSame('pending', data_get($pb->fresh()->raw_payload, 'review.status'));
        $this->assertDatabaseMissing('payment_slip_claims', ['payment_id' => $pb->id]);
        $this->assertDatabaseCount('orders', 1);
        $this->postJson("/api/vendor/payment-reviews/{$pb->id}/decision", ['attempt_id' => $newAttempt, 'approve' => true])->assertOk();
        $this->assertDatabaseCount('orders', 2);
        $this->assertDatabaseCount('kitchen_tickets', 2);
        $this->assertDatabaseHas('payment_verification_attempts', [
            'id' => $newAttempt,
            'transaction_reference' => "MANUAL-APPROVAL-{$pb->id}-{$newAttempt}",
        ]);
        $this->assertDatabaseCount('cart_items', 1);
        $this->assertDatabaseHas('cart_items', ['vendor_menu_id' => $laterMenu->id]);
        $this->assertDatabaseHas('notification_outbox', ['user_id' => $aUser->id, 'type' => 'payment.vendor_review']);
    }
}
