<?php

namespace App\Services;

use App\Models\CheckoutSession;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\User;
use App\Models\VendorMenuOption;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class CheckoutService
{
    protected CartService $cartService;

    protected PricingService $pricingService;

    public function __construct(CartService $cartService, PricingService $pricingService)
    {
        $this->cartService = $cartService;
        $this->pricingService = $pricingService;
    }

    /**
     * Creates a Checkout Session from user's current Cart.
     */
    public function createSession(User $user): CheckoutSession
    {
        $cartItems = $this->cartService->getCart($user);

        if ($cartItems->isEmpty()) {
            throw ValidationException::withMessages([
                'cart' => ['ตะกร้าสินค้าของคุณว่างเปล่า ไม่สามารถดำเนินการสั่งซื้อได้'],
            ]);
        }

        return DB::transaction(function () use ($user, $cartItems) {
            // 1. Validate each cart item against limits and availability.
            foreach ($cartItems as $item) {
                $menu = $item->vendorMenu;
                $vendor = $menu->vendor;

                // Menu availability
                if (! $menu->is_available) {
                    throw ValidationException::withMessages([
                        'menu' => ['เมนูอาหาร "'.($menu->food->name ?? $menu->name).'" ไม่พร้อมให้บริการในขณะนี้'],
                    ]);
                }

                // Vendor status
                if (! $vendor->is_open || ! $vendor->is_active) {
                    throw ValidationException::withMessages([
                        'vendor' => ['ร้านค้า "'.($vendor->shop_name ?? $vendor->name).'" ปิดทำการหรือไม่พร้อมให้บริการในขณะนี้'],
                    ]);
                }

                // Daily order quota limit check
                if ($menu->daily_limit !== null) {
                    $orderedToday = OrderItem::whereHas('order', function ($q) use ($user) {
                        $q->where('user_id', $user->id)
                            ->whereDate('created_at', now()->toDateString());
                    })
                        ->where('vendor_menu_id', $menu->id)
                        ->sum('quantity');

                    if (($orderedToday + $item->quantity) > $menu->daily_limit) {
                        throw ValidationException::withMessages([
                            'limit' => ['คุณสั่งเมนู "'.($menu->food->name ?? $menu->name).'" เกินโควตาจำกัดรายวันแล้ว'],
                        ]);
                    }
                }

            }

            // 2. Fetch summary prices from central PricingService
            $pricing = $this->pricingService->calculateCart($user, $cartItems);

            // 3. Create session. Promotion columns remain for historical compatibility,
            // but new Vendor ordering does not apply or snapshot promotions.
            $expirationMin = (int) config('pricing.checkout_expiration_minutes', 15);
            $pricingSnapshot = $pricing;
            $pricingSnapshot['source_cart_item_ids'] = $cartItems
                ->pluck('id')
                ->map(fn ($id) => (int) $id)
                ->values()
                ->all();

            $session = CheckoutSession::create([
                'uuid' => (string) Str::uuid(),
                'user_id' => $user->id,
                'subtotal' => $pricing['subtotal'],
                'discount' => $pricing['discount'],
                'service_charge' => $pricing['service_fee'],
                'vat' => $pricing['vat'],
                'grand_total' => $pricing['grand_total'],
                'promotion_snapshot' => null,
                'pricing_snapshot' => $pricingSnapshot,
                'status' => 'draft',
                'expires_at' => now()->addMinutes($expirationMin),
            ]);

            // 4. Create checkout items snapshots
            foreach ($cartItems as $item) {
                $menu = $item->vendorMenu;

                // Base options snapshot format matching 6A.5 format
                $richOptions = [];
                if (is_array($item->selected_options) && isset($item->selected_options[0]['id'])) {
                    $richOptions = $item->selected_options;
                } else {
                    $options = VendorMenuOption::whereIn('id', $item->selected_options ?? [])->get();
                    $richOptions = $options->map(function ($opt) {
                        return [
                            'id' => $opt->id,
                            'name' => $opt->name,
                            'price' => (float) $opt->price_adjustment,
                            'price_adjustment' => (float) $opt->price_adjustment,
                        ];
                    })->toArray();
                }

                $menuSnapshot = [
                    'id' => $menu->id,
                    'name' => $menu->food->name ?? $menu->name,
                    'description' => $menu->description ?? $menu->food->description ?? '',
                    'image' => $menu->image ?? $menu->food->default_image ?? '',
                    'base_price' => (float) $menu->price,
                    'nutrition' => [
                        'calories' => (float) ($menu->nutrition?->calories ?? 0),
                        'protein' => (float) ($menu->nutrition?->protein ?? 0),
                        'carbs' => (float) ($menu->nutrition?->carbs ?? 0),
                        'fat' => (float) ($menu->nutrition?->fat ?? 0),
                        'sugar' => (float) ($menu->nutrition?->sugar ?? 0),
                        'sodium' => (float) ($menu->nutrition?->sodium ?? 0),
                    ],
                ];

                $session->items()->create([
                    'vendor_menu_id' => $menu->id,
                    'menu_snapshot' => $menuSnapshot,
                    'selected_options' => $richOptions,
                    'quantity' => $item->quantity,
                    'unit_price' => (float) $item->unit_price,
                    'subtotal' => (float) $item->subtotal,
                    'notes' => $item->note,
                ]);
            }

            // Keep the source items visible while payment is pending. Only the
            // snapshotted rows are removed after every payment for this
            // checkout has been confirmed as paid.

            return $session->load('items');
        });
    }

    /**
     * Get checkout session detail (handling auto-expiration).
     */
    public function getSession(string $uuid): CheckoutSession
    {
        $session = CheckoutSession::where('uuid', $uuid)->with('items')->firstOrFail();

        // Auto-expire session if it's draft and past expiration time
        if ($session->status === 'draft' && now()->gt($session->expires_at)) {
            $session->update(['status' => 'expired']);
        }

        return $session;
    }

    /**
     * Cancel checkout session (releasing reservation).
     */
    public function cancelSession(string $uuid): bool
    {
        $session = CheckoutSession::where('uuid', $uuid)->firstOrFail();

        if ($session->status === 'draft') {
            $session->update(['status' => 'expired']);

            return true;
        }

        return false;
    }
}
