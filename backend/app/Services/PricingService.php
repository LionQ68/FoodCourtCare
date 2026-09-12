<?php

namespace App\Services;

use App\Models\Order;
use App\Models\User;
use App\Models\VendorMenuOption;
use App\Support\ImagePathNormalizer;

class PricingService
{
    /**
     * Centralized function to calculate the entire cart pricing structure.
     */
    public function calculateCart(User $user, $cartItems = null)
    {
        if ($cartItems === null) {
            $cartItems = app(CartService::class)->getCart($user);
        }

        $precision = config('pricing.rounding_precision', 2);

        $itemsList = [];
        $subtotal = 0.0;
        $totalEstimatedCookTime = 0;
        $vendorGroupings = [];
        $applicationUrl = request()->getSchemeAndHttpHost();

        foreach ($cartItems as $item) {
            $menu = $item->vendorMenu;
            $vendor = $menu->vendor;
            $rawImage = $menu->image ?? $menu->food->default_image;

            // Item subtotal
            $itemSubtotal = $this->calculateItemSubtotal((float) $item->unit_price, (int) $item->quantity);
            $subtotal += $itemSubtotal;

            // Map options
            $itemOptions = [];
            if ($item->selected_options) {
                // If it is structured snapshots
                if (is_array($item->selected_options) && isset($item->selected_options[0]['id'])) {
                    foreach ($item->selected_options as $opt) {
                        $itemOptions[] = [
                            'id' => $opt['id'],
                            'name' => $opt['name'],
                            'price_adjustment' => (float) ($opt['price_adjustment'] ?? $opt['price'] ?? 0.0),
                        ];
                    }
                } else {
                    // Fallback to option model fetching
                    $rawOpts = VendorMenuOption::whereIn('id', $item->selected_options)->get();
                    foreach ($rawOpts as $opt) {
                        $itemOptions[] = [
                            'id' => $opt->id,
                            'name' => $opt->name,
                            'price_adjustment' => (float) $opt->price_adjustment,
                        ];
                    }
                }
            }

            $cookTimeVal = (int) $menu->cook_time_minutes;
            $itemCookTime = $cookTimeVal * $item->quantity;
            $totalEstimatedCookTime = max($totalEstimatedCookTime, $itemCookTime);

            $itemsList[] = [
                'id' => $item->id,
                'vendor_menu_id' => $menu->id,
                'name' => $menu->food->name ?? $menu->name,
                'image' => $rawImage,
                'image_url' => ImagePathNormalizer::normalize($rawImage, $applicationUrl),
                'quantity' => $item->quantity,
                'unit_price' => (float) $item->unit_price,
                'subtotal' => $itemSubtotal,
                'note' => $item->note,
                'selected_options' => $itemOptions,
                'estimated_cook_time' => $itemCookTime,
            ];

            // Vendor calculations
            $vendorId = $vendor->id;
            if (! isset($vendorGroupings[$vendorId])) {
                $vendorGroupings[$vendorId] = [
                    'vendor_id' => $vendorId,
                    'shop_name' => $vendor->shop_name ?? $vendor->name,
                    'logo' => $vendor->logo,
                    'subtotal' => 0.0,
                    'estimated_cook_time' => 0,
                    'items' => [],
                ];
            }

            $vendorGroupings[$vendorId]['subtotal'] += $itemSubtotal;
            $vendorGroupings[$vendorId]['estimated_cook_time'] = max(
                $vendorGroupings[$vendorId]['estimated_cook_time'],
                $itemCookTime
            );
            $vendorGroupings[$vendorId]['items'][] = $item->id;
        }

        // Apply service charge
        $serviceFee = $this->calculateServiceCharge($subtotal);

        // Promotions are retained as legacy admin data but are not applied to
        // new Vendor ordering flows.
        $discount = 0.0;

        // Calculate VAT
        $vatType = config('pricing.vat_type', 'exclusive');
        $taxableAmount = max(0, $subtotal - $discount + $serviceFee);
        $vat = $this->calculateVAT($taxableAmount);

        // Calculate Grand Total
        $grandTotal = $this->calculateGrandTotal($subtotal, $discount, $serviceFee, $vat);

        return [
            'vendors' => array_values($vendorGroupings),
            'items' => $itemsList,
            'subtotal' => round($subtotal, $precision),
            'service_fee' => round($serviceFee, $precision),
            'discount' => round($discount, $precision),
            'grand_total' => round($grandTotal, $precision),
            'vat' => round($vat, $precision),
            'estimated_cook_time' => $totalEstimatedCookTime,
        ];
    }

    /**
     * Calculates order pricing.
     */
    public function calculateOrder($orderOrSubtotal, ?User $user = null)
    {
        $precision = config('pricing.rounding_precision', 2);

        if ($orderOrSubtotal instanceof Order) {
            $subtotal = (float) $orderOrSubtotal->subtotal;
            $user = $orderOrSubtotal->user;
        } else {
            $subtotal = (float) $orderOrSubtotal;
        }

        $serviceFee = $this->calculateServiceCharge($subtotal);
        $discount = 0.0;

        $taxableAmount = max(0, $subtotal - $discount + $serviceFee);
        $vat = $this->calculateVAT($taxableAmount);

        $grandTotal = $this->calculateGrandTotal($subtotal, $discount, $serviceFee, $vat);

        return [
            'subtotal' => round($subtotal, $precision),
            'discount' => round($discount, $precision),
            'service_charge' => round($serviceFee, $precision),
            'vat' => round($vat, $precision),
            'grand_total' => round($grandTotal, $precision),
        ];
    }

    public function calculateItemSubtotal(float $unitPrice, int $quantity): float
    {
        $precision = config('pricing.rounding_precision', 2);

        return round($unitPrice * $quantity, $precision);
    }

    public function calculateOptionPrice($option): float
    {
        $precision = config('pricing.rounding_precision', 2);

        return round((float) ($option->price_adjustment ?? 0.00), $precision);
    }

    public function calculateVendorSubtotal($items): float
    {
        $precision = config('pricing.rounding_precision', 2);
        $total = 0.0;
        foreach ($items as $item) {
            $total += $this->calculateItemSubtotal((float) $item->unit_price, (int) $item->quantity);
        }

        return round($total, $precision);
    }

    public function calculateServiceCharge(float $subtotal): float
    {
        return 0.0;
    }

    public function calculateVAT(float $taxableAmount): float
    {
        return 0.0;
    }

    public function calculateGrandTotal(float $subtotal, float $discount, float $serviceCharge, float $vat): float
    {
        $precision = config('pricing.rounding_precision', 2);
        $type = config('pricing.vat_type', 'exclusive');

        if ($type === 'inclusive') {
            $total = $subtotal - $discount + $serviceCharge;
        } else {
            $total = $subtotal - $discount + $serviceCharge + $vat;
        }

        return round(max(0.00, $total), $precision);
    }

    public function applyPromotion(float $subtotal, User $user): float
    {
        return 0.0;
    }
}
