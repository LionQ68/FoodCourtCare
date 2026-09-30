<?php

namespace App\Services;

use App\Models\CheckoutSession;
use App\Models\CartItem;
use App\Models\Order;
use App\Models\Payment;
use App\Models\Queue;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\Payments\PaymentProviderInterface;
use App\Services\Payments\TransferReceiver;
use App\Services\Payments\VendorTransferReceiver;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class PaymentService
{
    protected CheckoutService $checkoutService;

    protected PricingService $pricingService;

    protected PaymentProviderInterface $paymentProvider;

    public function __construct(
        CheckoutService $checkoutService,
        PricingService $pricingService,
        PaymentProviderInterface $paymentProvider
    ) {
        $this->checkoutService = $checkoutService;
        $this->pricingService = $pricingService;
        $this->paymentProvider = $paymentProvider;
    }

    /**
     * Creates a payment intent from checkout session.
     */
    public function createPaymentIntent(string $checkoutSessionUuid, string $providerName = 'dummy'): Payment
    {
        return DB::transaction(function () use ($checkoutSessionUuid, $providerName) {
            $session = CheckoutSession::where('uuid', $checkoutSessionUuid)->lockForUpdate()->firstOrFail();
            if (Payment::where('checkout_session_id', $session->id)->exists()) {
                throw ValidationException::withMessages(['payment' => ['รายการนี้มีคำร้องชำระเงินแล้ว กรุณาใช้รายการเดิม']]);
            }

            return $this->buildPaymentIntent($checkoutSessionUuid, $providerName);
        });
    }

    private function buildPaymentIntent(string $checkoutSessionUuid, string $providerName): Payment
    {
        $session = $this->checkoutService->getSession($checkoutSessionUuid);

        // Auto-expiration check
        if ($session->status === 'expired' || now()->gt($session->expires_at)) {
            $session->update(['status' => 'expired']);
            throw ValidationException::withMessages([
                'checkout' => ['รายการเช็คเอาต์นี้หมดอายุแล้ว ไม่สามารถดำเนินการชำระเงินได้'],
            ]);
        }

        if ($session->status !== 'draft') {
            throw ValidationException::withMessages([
                'checkout' => ['รายการเช็คเอาต์นี้ไม่ได้อยู่ในสถานะรอชำระเงิน'],
            ]);
        }

        if ($providerName === 'counter') {
            return DB::transaction(function () use ($session) {
                // Create counter payment intent
                $payment = Payment::create([
                    'checkout_session_id' => $session->id,
                    'provider' => 'counter',
                    'provider_reference' => 'counter_ref_'.uniqid(),
                    'payment_method' => 'counter',
                    'status' => 'pending',
                    'amount' => $session->grand_total,
                    'currency' => 'THB',
                    'raw_payload' => ['provider' => 'counter', 'status' => 'pending'],
                ]);

                // Confirm checkout session immediately
                $session->update(['status' => 'confirmed']);

                // Generate split Orders by vendor (but status is pending, not paid!)
                $itemsByVendor = $session->items->groupBy(function ($item) {
                    return $item->vendorMenu->vendor_id;
                });

                $firstOrderId = null;

                foreach ($itemsByVendor as $vendorId => $items) {
                    $vendorSubtotal = 0.0;
                    foreach ($items as $item) {
                        $vendorSubtotal += (float) $item->subtotal;
                    }

                    $vendorPricing = $this->pricingService->calculateOrder($vendorSubtotal, $session->user);

                    $order = Order::create([
                        'user_id' => $session->user_id,
                        'vendor_id' => $vendorId,
                        'payment_id' => $payment->id,
                        'order_number' => 'FCC-'.now()->format('ymdHis').'-'.random_int(1000, 9999),
                        'status' => 'pending', // Starts as pending payment
                        'subtotal' => $vendorPricing['subtotal'],
                        'tax' => $vendorPricing['vat'],
                        'total' => $vendorPricing['grand_total'],
                        'notes' => $items->pluck('notes')->first(),
                        'ordered_at' => now(),
                    ]);

                    if (! $firstOrderId) {
                        $firstOrderId = $order->id;
                    }

                    // Associate order items
                    foreach ($items as $item) {
                        $menu = VendorMenu::query()->with('nutrition')->findOrFail($item->vendor_menu_id);
                        $order->items()->create([
                            'vendor_menu_id' => $item->vendor_menu_id,
                            'quantity' => $item->quantity,
                            'unit_price' => $item->unit_price,
                            'total_price' => $item->subtotal,
                            'notes' => $item->notes,
                            'nutrition_snapshot' => $this->nutritionSnapshotForMenu($menu),
                        ]);

                    }

                    // Create queue number (but don't send to kitchen yet)
                    $order->queue()->create([
                        'vendor_id' => $vendorId,
                        'queue_number' => $this->nextQueueNumber((int) $vendorId),
                        'status' => 'waiting',
                        'estimated_wait_minutes' => max(5, $items->sum('quantity') * 7),
                    ]);

                    // Log status
                    $order->statusLogs()->create([
                        'changed_by' => $session->user_id,
                        'from_status' => null,
                        'to_status' => 'pending',
                        'note' => 'สั่งอาหารแบบชำระเงินที่หน้าร้าน รอการอนุมัติการชำระเงิน',
                    ]);
                }

                // Link the first generated order ID to the payment log
                $payment->update(['order_id' => $firstOrderId]);

                return $payment;
            });
        }

        // Create intent (legacy / standard dummy flow)
        $intent = $this->paymentProvider->createIntent((float) $session->grand_total, 'THB', [
            'checkout_session_uuid' => $session->uuid,
        ]);

        return Payment::create([
            'checkout_session_id' => $session->id,
            'provider' => $providerName,
            'provider_reference' => $intent['provider_reference'],
            'payment_method' => 'card',
            'status' => 'pending',
            'amount' => $session->grand_total,
            'currency' => 'THB',
            'raw_payload' => $intent,
        ]);
    }

    public function createTransferPayments(string $uuid): Collection
    {
        return DB::transaction(function () use ($uuid) {
            $session = CheckoutSession::where('uuid', $uuid)->lockForUpdate()->firstOrFail();
            $existing = Payment::where('checkout_session_id', $session->id)->get();
            if ($existing->isNotEmpty()) {
                if (! $existing->every(fn ($p) => in_array(data_get($p->raw_payload, 'flow'), ['vendor_transfer_ocr_v1', 'vendor_transfer_review_v1'], true))) {
                    throw ValidationException::withMessages(['payment' => ['รายการนี้ใช้รูปแบบชำระเงินเดิม หากโอนแล้วอย่าโอนซ้ำ กรุณาติดต่อผู้ดูแล']]);
                }

                return $existing;
            }
            if ($session->status !== 'draft' || now()->gt($session->expires_at)) {
                throw ValidationException::withMessages(['checkout' => ['รายการเช็คเอาต์หมดอายุหรือไม่ได้รอชำระเงิน']]);
            }
            $groups = $session->items->groupBy(fn ($item) => $item->vendorMenu->vendor_id)->sortKeys();
            $subtotal = (float) $session->items->sum('subtotal');
            if ($groups->isEmpty() || $subtotal <= 0 || (float) $session->grand_total <= 0) {
                throw ValidationException::withMessages(['payment' => ['ยอดชำระเงินไม่ถูกต้อง']]);
            }
            $payments = collect();
            $cumulative = $allocated = $allocatedTax = 0;
            foreach ($groups as $vendorId => $items) {
                $vendor = Vendor::lockForUpdate()->findOrFail($vendorId);
                $receiver = VendorTransferReceiver::snapshot($vendor);
                $part = (float) $items->sum('subtotal');
                $cumulative += $part;
                $totalCents = (int) round((float) $session->grand_total * 100 * $cumulative / $subtotal);
                $taxCents = (int) round((float) $session->vat * 100 * $cumulative / $subtotal);
                $pricing = ['subtotal' => $part, 'vat' => ($taxCents - $allocatedTax) / 100, 'grand_total' => ($totalCents - $allocated) / 100];
                $payments->push(Payment::create([
                    'checkout_session_id' => $session->id, 'vendor_id' => $vendorId,
                    'provider' => 'vendor_review', 'provider_reference' => 'vendor_transfer_'.Str::uuid(),
                    'payment_method' => 'bank_transfer', 'status' => 'pending', 'amount' => $pricing['grand_total'], 'currency' => 'THB',
                    'raw_payload' => ['flow' => 'vendor_transfer_review_v1', 'receiver' => $receiver, 'vendor_pricing' => [$vendorId => $pricing], 'verification_method' => 'vendor_review', 'bank_verified' => false],
                ]));
                $allocated = $totalCents;
                $allocatedTax = $taxCents;
            }
            $session->update(['status' => 'confirmed']);

            return $payments;
        });
    }

    /** One central transfer per checkout; retained for bank-API mode. */
    public function createCentralTransferPayment(string $uuid): Collection
    {
        return DB::transaction(function () use ($uuid): Collection {
            $session = CheckoutSession::where('uuid', $uuid)
                ->lockForUpdate()->firstOrFail();
            $existing = Payment::where('checkout_session_id', $session->id)->get();
            if ($existing->isNotEmpty()) {
                if ($existing->count() !== 1 || data_get($existing->first()->raw_payload, 'flow') !== 'central_transfer_v1') {
                    throw ValidationException::withMessages(['payment' => ['รายการนี้ใช้รูปแบบการชำระเงินเดิม กรุณาสร้างรายการสั่งซื้อใหม่']]);
                }

                return $existing;
            }
            if ($session->status !== 'draft' || now()->gt($session->expires_at)) {
                throw ValidationException::withMessages(['checkout' => ['รายการเช็คเอาต์หมดอายุหรือไม่อยู่ในสถานะรอชำระเงิน']]);
            }
            $receiver = TransferReceiver::snapshot();
            $groups = $session->items->groupBy(fn ($item) => $item->vendorMenu->vendor_id)->sortKeys();
            if ($groups->isEmpty() || (float) $session->grand_total <= 0) {
                throw ValidationException::withMessages(['payment' => ['ไม่พบยอดชำระเงินที่ถูกต้อง']]);
            }
            // Allocate the immutable checkout total in satang; rounding never changes the charged total.
            $pricing = [];
            $cumulative = 0;
            $allocated = 0;
            $allocatedTax = 0;
            $subtotal = (float) $session->items->sum('subtotal');
            foreach ($groups as $vendorId => $items) {
                $part = (float) $items->sum('subtotal');
                $cumulative += $part;
                $totalCents = (int) round((float) $session->grand_total * 100 * $cumulative / $subtotal);
                $taxCents = (int) round((float) $session->vat * 100 * $cumulative / $subtotal);
                $pricing[$vendorId] = ['subtotal' => $part, 'vat' => ($taxCents - $allocatedTax) / 100, 'grand_total' => ($totalCents - $allocated) / 100];
                $allocated = $totalCents;
                $allocatedTax = $taxCents;
            }
            $payment = Payment::create([
                'checkout_session_id' => $session->id,
                'vendor_id' => null,
                'provider' => 'easyslip',
                'provider_reference' => 'transfer_'.Str::uuid(),
                'payment_method' => 'bank_transfer',
                'status' => 'pending',
                'amount' => $session->grand_total,
                'currency' => 'THB',
                'raw_payload' => ['flow' => 'central_transfer_v1', 'receiver' => $receiver, 'vendor_pricing' => $pricing],
            ]);
            // Lock checkout editing, but do not create orders or kitchen tickets.
            $session->update(['status' => 'confirmed']);

            return collect([$payment]);
        });
    }

    /**
     * Verify payment with reference.
     */
    public function verifyPayment(int $paymentId): Payment
    {
        $payment = Payment::findOrFail($paymentId);
        if (in_array($payment->payment_method, ['counter', 'bank_transfer'], true)) {
            return $payment;
        }

        $result = $this->paymentProvider->verify($payment->provider_reference);

        if (($result['status'] ?? '') === 'paid') {
            $this->confirmPayment($payment, $result);
        }

        return $payment->refresh();
    }

    /**
     * Confirms the payment (idempotent webhook/callback confirmation).
     */
    public function confirmPayment(Payment $payment, array $callbackPayload): void
    {
        // 1. Idempotency Check: if already paid, skip to prevent double executions
        if ($payment->status === 'paid') {
            return;
        }

        DB::transaction(function () use ($payment, $callbackPayload) {
            $payment = Payment::query()->lockForUpdate()->findOrFail($payment->id);
            if ($payment->status === 'paid') {
                return;
            }
            if ($payment->payment_method === 'bank_transfer') {
                $attempt = $payment->verificationAttempts()
                    ->where('id', $callbackPayload['slip_verification_attempt_id'] ?? 0)
                    ->where('provider', $payment->provider)->where('status', 'validated')->first();
                $claim = DB::table('payment_slip_claims')->where('payment_id', $payment->id)
                    ->where('attempt_id', $attempt?->id)->first();
                $allowed = ($payment->provider === 'easyslip' && data_get($payment->raw_payload, 'flow') === 'central_transfer_v1')
                    || ($payment->provider === 'vendor_review' && $payment->vendor_id
                        && data_get($payment->raw_payload, 'review.status') === 'approved'
                        && (int) data_get($payment->raw_payload, 'review.attempt_id') === (int) $attempt?->id
                        && (int) data_get($payment->raw_payload, 'review.reviewed_by') === (int) $payment->vendor?->user_id);
                if (! $attempt || ! $claim || ! $allowed) {
                    throw ValidationException::withMessages(['payment' => ['ต้องตรวจสอบสลิปจริงก่อนยืนยันการชำระเงิน']]);
                }
                $attempt->update(['status' => 'verified', 'verified_at' => now()]);
            }
            $session = $payment->checkoutSession;

            // Double check session status
            if ($payment->payment_method !== 'bank_transfer' && ($session->status === 'expired' || now()->gt($session->expires_at))) {
                $session->update(['status' => 'expired']);
                $payment->update([
                    'status' => 'failed',
                    'raw_payload' => array_merge($payment->raw_payload ?? [], $callbackPayload, ['error' => 'Checkout session expired']),
                ]);
                throw ValidationException::withMessages([
                    'checkout' => ['รายการเช็คเอาต์นี้หมดอายุแล้ว ไม่สามารถยืนยันคำสั่งซื้อได้'],
                ]);
            }

            // Confirm payment details
            $payment->update([
                'status' => 'paid',
                'paid_at' => now(),
                'raw_payload' => array_merge($payment->raw_payload ?? [], $callbackPayload, [
                    'verification_method' => $payment->provider,
                    'bank_verified' => $payment->provider === 'easyslip',
                ]),
            ]);

            // Confirm checkout session
            $session->update(['status' => 'confirmed']);

            // 2. Generate split Orders by vendor
            $itemsByVendor = $session->items->filter(fn ($item) => $payment->vendor_id === null || (int) $item->vendorMenu->vendor_id === (int) $payment->vendor_id)->groupBy(function ($item) {
                return $item->vendorMenu->vendor_id;
            })->sortKeys();
            if ($itemsByVendor->isEmpty()) {
                throw ValidationException::withMessages(['payment' => ['ไม่พบรายการอาหารของร้านนี้']]);
            }

            $firstOrderId = null;

            foreach ($itemsByVendor as $vendorId => $items) {
                $vendorSubtotal = 0.0;
                foreach ($items as $item) {
                    $vendorSubtotal += (float) $item->subtotal;
                }

                // Compute prices for this specific vendor
                $vendorPricing = $payment->payment_method === 'bank_transfer'
                    ? $payment->raw_payload['vendor_pricing'][$vendorId]
                    : $this->pricingService->calculateOrder($vendorSubtotal, $session->user);

                // Create Order
                $order = Order::create([
                    'user_id' => $session->user_id,
                    'vendor_id' => $vendorId,
                    'payment_id' => $payment->id,
                    'order_number' => 'FCC-'.now()->format('ymdHis').'-'.random_int(1000, 9999),
                    'status' => 'pending',
                    'subtotal' => $vendorPricing['subtotal'],
                    'tax' => $vendorPricing['vat'],
                    'total' => $vendorPricing['grand_total'],
                    'notes' => $items->pluck('notes')->first(),
                    'ordered_at' => now(),
                ]);

                if (! $firstOrderId) {
                    $firstOrderId = $order->id;
                }

                // Create OrderItems
                foreach ($items as $item) {
                    $menu = VendorMenu::query()->with('nutrition')->findOrFail($item->vendor_menu_id);
                    $order->items()->create([
                        'vendor_menu_id' => $item->vendor_menu_id,
                        'quantity' => $item->quantity,
                        'unit_price' => $item->unit_price,
                        'total_price' => $item->subtotal,
                        'notes' => $item->notes,
                        'nutrition_snapshot' => $this->nutritionSnapshotForMenu($menu),
                    ]);

                }

                // Transition order to paid status via fulfillment state machine
                app(OrderFulfillmentService::class)->changeStatus($order, 'paid', 'system');

                // Create Order status log
                $order->statusLogs()->create([
                    'changed_by' => $session->user_id,
                    'from_status' => null,
                    'to_status' => 'paid',
                    'note' => 'ชำระเงินเสร็จสิ้น ยืนยันคำสั่งซื้อ',
                ]);

                $order->queue()->create([
                    'vendor_id' => $vendorId,
                    'queue_number' => $this->nextQueueNumber((int) $vendorId),
                    'status' => 'waiting',
                    'estimated_wait_minutes' => max(5, min(45, $order->items()->sum('quantity') * 7)),
                ]);

                // 5. Trigger Kitchen Tickets
                app(KitchenService::class)->createTicketsFromOrder($order);

                // 6. Trigger Kitchen Analytics metrics recalculation
                app(KitchenAnalyticsService::class)->calculateDailyMetrics($vendorId, now()->toDateString());
            }

            // Link the first generated order ID to the payment log
            $payment->update(['order_id' => $firstOrderId]);

            $this->clearPaidCheckoutItemsFromCart($session);
        });
    }

    /**
     * Keep checkout items in the cart until every split payment succeeds.
     * Delete only rows captured by this checkout so newer cart additions are
     * never cleared as a side effect of an older payment completing.
     */
    private function clearPaidCheckoutItemsFromCart(CheckoutSession $session): void
    {
        $hasUnpaidPayment = Payment::query()
            ->where('checkout_session_id', $session->id)
            ->where('status', '!=', 'paid')
            ->exists();

        if ($hasUnpaidPayment) {
            return;
        }

        $sourceIds = collect(data_get($session->pricing_snapshot, 'source_cart_item_ids', []))
            ->map(fn ($id) => (int) $id)
            ->filter()
            ->unique()
            ->values();

        if ($sourceIds->isEmpty()) {
            return;
        }

        CartItem::query()
            ->where('user_id', $session->user_id)
            ->whereIn('id', $sourceIds)
            ->delete();
    }

    /**
     * Issues full refund for a paid payment.
     */
    public function refundPayment(int $paymentId): Payment
    {
        $payment = Payment::findOrFail($paymentId);

        if ($payment->payment_method === 'bank_transfer') {
            throw ValidationException::withMessages(['payment' => ['การโอนเงินต้องคืนเงินจริงและตรวจสอบหลักฐาน ไม่รองรับการคืนเงินจำลอง']]);
        }

        if ($payment->status !== 'paid') {
            throw new \InvalidArgumentException('ไม่สามารถทำรายการคืนเงินได้ เนื่องจากรายการชำระเงินนี้ไม่มีสถานะเสร็จสิ้น');
        }

        return DB::transaction(function () use ($payment) {
            // Call gateway refund
            $result = $this->paymentProvider->refund($payment->provider_reference, (float) $payment->amount);

            $payment->update([
                'status' => 'refunded',
                'raw_payload' => array_merge($payment->raw_payload ?? [], $result),
            ]);

            // Update associated order status (if linked)
            if ($payment->order_id) {
                // Find all orders linked via the checkout session of this payment
                $orders = Order::where('user_id', $payment->checkoutSession->user_id)
                    ->whereDate('created_at', $payment->created_at->toDateString())
                    ->get();

                foreach ($orders as $order) {
                    $order->update(['status' => 'cancelled']);
                    $order->statusLogs()->create([
                        'changed_by' => $payment->checkoutSession->user_id,
                        'from_status' => $order->status,
                        'to_status' => 'cancelled',
                        'note' => 'คืนเงินชำระสินค้า',
                    ]);
                }
            }

            return $payment;
        });
    }

    private function nutritionSnapshotForMenu(VendorMenu $menu): array
    {
        $nutrition = $menu->nutrition;

        $snapshot = [
            'calories' => (float) ($nutrition?->calories ?? 0),
            'protein' => (float) ($nutrition?->protein ?? 0),
            'carbs' => (float) ($nutrition?->carbs ?? 0),
            'fat' => (float) ($nutrition?->fat ?? 0),
            'sugar' => (float) ($nutrition?->sugar ?? 0),
            'sodium' => (float) ($nutrition?->sodium ?? 0),
        ];

        $calculation = app(NutritionService::class)->calculateMenuNutrition(
            (int) $menu->food_id,
            (int) $menu->vendor_id
        );

        return $calculation === null ? $snapshot : [
            ...$snapshot,
            'nutrient_values' => $calculation['nutrient_values'] ?? [],
            'calculation_status' => $calculation['status'] ?? null,
        ];
    }

    private function nextQueueNumber(int $vendorId): int
    {
        // Serialise queue allocation per vendor. Counting today's orders can
        // reuse a number that is still protected by the database unique key.
        DB::table('vendors')
            ->where('id', $vendorId)
            ->lockForUpdate()
            ->value('id');

        return ((int) Queue::query()
            ->where('vendor_id', $vendorId)
            ->orderByDesc('queue_number')
            ->lockForUpdate()
            ->value('queue_number')) + 1;
    }
}
