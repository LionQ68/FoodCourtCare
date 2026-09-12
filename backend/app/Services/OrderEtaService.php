<?php

namespace App\Services;

use App\Models\KitchenTicket;
use App\Models\Order;
use Carbon\Carbon;

class OrderEtaService
{
    /**
     * Recalculate ETA for an order based on current queue load.
     */
    public function calculateEtas(Order $order): Order
    {
        $order->loadMissing('items.menu.food.activeRecipe');

        // 1. Base cook time: max cooking time of items in the order
        $maxItemCookTime = 0;
        $requiresCooking = false;
        foreach ($order->items as $item) {
            $menu = $item->menu;
            if ($menu?->isReadyToServe()) {
                continue;
            }

            $requiresCooking = true;
            $itemCookTime = $menu ? (int) $menu->cook_time_minutes : 10;
            if ($itemCookTime > $maxItemCookTime) {
                $maxItemCookTime = $itemCookTime;
            }
        }
        if ($requiresCooking && $maxItemCookTime === 0) {
            $maxItemCookTime = 10;
        }

        // 2. Queue factor: count of active kitchen tickets ahead
        $ticketsAhead = KitchenTicket::where('vendor_id', $order->vendor_id)
            ->whereIn('status', ['pending', 'accepted', 'cooking'])
            ->where('created_at', '<', $order->ordered_at ?: now())
            ->count();

        // 5 minutes added per ticket ahead in queue
        $queueBuffer = $requiresCooking ? $ticketsAhead * 5 : 0;
        $totalWaitMinutes = $maxItemCookTime + $queueBuffer;

        $orderedAt = $order->ordered_at ?: $order->created_at ?: now();
        $estimatedReady = $requiresCooking
            ? Carbon::parse($orderedAt)->addMinutes($totalWaitMinutes)
            : now();
        $estimatedComplete = Carbon::parse($estimatedReady)->addMinutes(2); // 2 minutes pickup delivery buffer

        $order->update([
            'estimated_ready_at' => $estimatedReady,
            'estimated_complete_at' => $estimatedComplete,
        ]);

        return $order;
    }
}
