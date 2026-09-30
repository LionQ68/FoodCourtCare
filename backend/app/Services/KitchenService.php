<?php

namespace App\Services;

use App\Events\KitchenTicketCreated;
use App\Events\KitchenTicketUpdated;
use App\Models\KitchenTicket;
use App\Models\KitchenTicketItem;
use App\Models\Order;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class KitchenService extends BaseService
{
    /**
     * Create kitchen tickets from paid order.
     */
    public function createTicketsFromOrder(Order $order): array
    {
        return DB::transaction(function () use ($order) {
            $order->loadMissing(['items.menu', 'queue']);

            // If tickets already exist for this order, just return them
            $existingTickets = KitchenTicket::query()->where('order_id', $order->id)->get();
            if ($existingTickets->isNotEmpty()) {
                return $existingTickets->all();
            }

            // Group items by vendor_id
            $orderItemsByVendor = $order->items->groupBy(function ($item) {
                return $item->menu->vendor_id;
            });

            $tickets = [];

            foreach ($orderItemsByVendor as $vendorId => $items) {
                // Queue is created once on the order and is the canonical number
                // shown to both the customer and KDS.
                $queueNumber = $order->queue
                    && (int) $order->queue->vendor_id === (int) $vendorId
                    ? (string) $order->queue->queue_number
                    : $this->assignQueueNumber($vendorId);

                $ticket = KitchenTicket::query()->create([
                    'order_id' => $order->id,
                    'vendor_id' => $vendorId,
                    'queue_number' => $queueNumber,
                    'status' => 'pending',
                    'priority' => 'normal',
                    'notes' => $order->notes,
                    'estimated_minutes' => 0,
                ]);

                foreach ($items as $item) {
                    KitchenTicketItem::query()->create([
                        'ticket_id' => $ticket->id,
                        'order_item_id' => $item->id,
                        'vendor_menu_id' => $item->vendor_menu_id,
                        'quantity' => $item->quantity,
                        'station_status' => 'pending',
                        'notes' => $item->notes,
                    ]);
                }

                // Estimate cooking time
                $estimatedTime = $this->estimateCookingTime($ticket);
                $ticket->update(['estimated_minutes' => $estimatedTime]);

                event(new KitchenTicketCreated($ticket));

                if ($order->status === 'paid') {
                    app(NotificationService::class)->vendorOrder($order);
                }

                $tickets[] = $ticket->load('items.vendorMenu');
            }

            return $tickets;
        });
    }

    /**
     * Assign daily resetting queue number.
     */
    public function assignQueueNumber(int $vendorId): string
    {
        $todayCount = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereDate('created_at', Carbon::today())
            ->count();

        return sprintf('A%03d', $todayCount + 1);
    }

    /**
     * Estimate cooking time based on menu items.
     */
    public function estimateCookingTime(KitchenTicket $ticket): int
    {
        $ticket->loadMissing('items.vendorMenu.food.activeRecipe');
        $maxCookTime = 0;
        $requiresCooking = false;
        foreach ($ticket->items as $item) {
            if ($item->vendorMenu?->isReadyToServe()) {
                continue;
            }

            $requiresCooking = true;
            $cookTime = $item->vendorMenu ? $item->vendorMenu->cook_time_minutes : 10;
            if ($cookTime > $maxCookTime) {
                $maxCookTime = $cookTime;
            }
        }

        return $requiresCooking ? ($maxCookTime ?: 10) : 0;
    }

    /**
     * Accept ticket.
     */
    public function acceptTicket(int $ticketId): KitchenTicket
    {
        return DB::transaction(function () use ($ticketId) {
            $ticket = KitchenTicket::query()->findOrFail($ticketId);

            if ($ticket->status !== 'pending') {
                throw new \InvalidArgumentException("ไม่สามารถยอมรับใบสั่งงานนี้ได้ (สถานะปัจจุบัน: {$ticket->status})");
            }

            $ticket->update(['status' => 'accepted']);
            $ticket->items()->update(['station_status' => 'accepted']);

            $ticket = $ticket->load('items.vendorMenu');
            event(new KitchenTicketUpdated($ticket));

            return $ticket;
        });
    }

    /**
     * Start cooking.
     */
    public function startCooking(int $ticketId): KitchenTicket
    {
        return DB::transaction(function () use ($ticketId) {
            $ticket = KitchenTicket::query()->findOrFail($ticketId);

            if ($ticket->status !== 'accepted') {
                throw new \InvalidArgumentException("ไม่สามารถเริ่มทำอาหารได้ (สถานะปัจจุบัน: {$ticket->status})");
            }

            $ticket->update([
                'status' => 'cooking',
                'started_at' => Carbon::now(),
            ]);
            $ticket->items()->update(['station_status' => 'cooking']);

            $ticket = $ticket->load('items.vendorMenu');
            event(new KitchenTicketUpdated($ticket));

            return $ticket;
        });
    }

    /**
     * Mark ready.
     */
    public function markReady(int $ticketId): KitchenTicket
    {
        return DB::transaction(function () use ($ticketId) {
            $ticket = KitchenTicket::query()->findOrFail($ticketId);

            if ($ticket->status !== 'cooking') {
                throw new \InvalidArgumentException("ไม่สามารถทำเครื่องหมายว่าเสร็จสิ้นได้ (สถานะปัจจุบัน: {$ticket->status})");
            }

            $ticket->update([
                'status' => 'ready',
                'finished_at' => Carbon::now(),
            ]);
            $ticket->items()->update(['station_status' => 'ready']);

            $ticket = $ticket->load('items.vendorMenu');
            event(new KitchenTicketUpdated($ticket));

            return $ticket;
        });
    }

    /**
     * Mark served.
     */
    public function markServed(int $ticketId): KitchenTicket
    {
        return DB::transaction(function () use ($ticketId) {
            $ticket = KitchenTicket::query()->findOrFail($ticketId);

            if ($ticket->status !== 'ready') {
                throw new \InvalidArgumentException("ไม่สามารถเสิร์ฟอาหารได้ (สถานะปัจจุบัน: {$ticket->status})");
            }

            $ticket->update([
                'status' => 'served',
                'served_at' => Carbon::now(),
            ]);
            $ticket->items()->update(['station_status' => 'served']);

            $ticket = $ticket->load('items.vendorMenu');
            event(new KitchenTicketUpdated($ticket));

            return $ticket;
        });
    }

    /**
     * Cancel ticket.
     */
    public function cancelTicket(int $ticketId): KitchenTicket
    {
        return DB::transaction(function () use ($ticketId) {
            $ticket = KitchenTicket::query()->findOrFail($ticketId);

            if (! in_array($ticket->status, ['pending', 'accepted'], true)) {
                throw new \InvalidArgumentException("ไม่สามารถยกเลิกใบสั่งงานในขั้นตอนนี้ได้ (สถานะปัจจุบัน: {$ticket->status})");
            }

            $ticket->update(['status' => 'cancelled']);

            $ticket = $ticket->load('items.vendorMenu');
            event(new KitchenTicketUpdated($ticket));

            return $ticket;
        });
    }
}
