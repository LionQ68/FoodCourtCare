<?php

namespace App\Services;

use App\Models\KitchenTicket;
use App\Models\Vendor;
use Carbon\Carbon;
use Illuminate\Support\Facades\Broadcast;
use Illuminate\Support\Facades\DB;

class KitchenRealtimeService extends BaseService
{
    /**
     * Broadcast live ticket update (or trigger custom KDS updates).
     */
    public function broadcastTicket(object $event): void
    {
        // Event broadcasting is handled natively by ShouldBroadcast.
    }

    /**
     * Reorder active queue: Urgent first, then High, then Normal.
     */
    public function reorderQueue(int $vendorId)
    {
        $tickets = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereIn('status', ['pending', 'accepted', 'cooking'])
            ->with('items.vendorMenu')
            ->get();

        return $tickets->sort(function ($a, $b) {
            $weights = ['urgent' => 3, 'high' => 2, 'normal' => 1];
            $wA = $weights[$a->priority] ?? 1;
            $wB = $weights[$b->priority] ?? 1;

            if ($wA !== $wB) {
                return $wB <=> $wA; // Descending priority
            }

            return $a->id <=> $b->id; // Ascending ID (creation order)
        })->values();
    }

    /**
     * Recalculate estimated waiting time for active tickets.
     */
    public function recalculateWaitingTime(int $vendorId): void
    {
        $sortedTickets = $this->reorderQueue($vendorId);

        $cumulative = 0;
        foreach ($sortedTickets as $ticket) {
            $cookTime = 0;
            foreach ($ticket->items as $item) {
                $itemTime = $item->vendorMenu ? $item->vendorMenu->cook_time_minutes : 10;
                if ($itemTime > $cookTime) {
                    $cookTime = $itemTime;
                }
            }
            if ($cookTime === 0) {
                $cookTime = 10;
            }

            $estimatedWait = $cumulative + $cookTime;
            $ticket->update(['estimated_minutes' => $estimatedWait]);

            $cumulative += $cookTime;
        }
    }

    /**
     * Broadcast updated admin dashboard metrics.
     */
    public function broadcastDashboard(): void
    {
        // Handled via native real-time notifications.
    }

    /**
     * Calculate Live KDS statistics for a vendor.
     */
    public function getLiveStats(int $vendorId): array
    {
        $sortedQueue = $this->reorderQueue($vendorId);

        $cookingCount = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->where('status', 'cooking')
            ->count();

        $readyCount = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->where('status', 'ready')
            ->count();

        $estimatedWait = 0;
        foreach ($sortedQueue as $ticket) {
            $cookTime = 0;
            foreach ($ticket->items as $item) {
                $itemTime = $item->vendorMenu ? $item->vendorMenu->cook_time_minutes : 10;
                if ($itemTime > $cookTime) {
                    $cookTime = $itemTime;
                }
            }
            $estimatedWait += ($cookTime ?: 10);
        }

        $currentTicket = $sortedQueue->firstWhere('status', 'cooking') ?: $sortedQueue->first();

        $avgCook = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereDate('created_at', Carbon::today())
            ->whereNotNull('started_at')
            ->whereNotNull('finished_at')
            ->get()
            ->avg(function ($t) {
                return $t->started_at->diffInMinutes($t->finished_at);
            });

        return [
            'current_queue' => $sortedQueue,
            'estimated_wait' => $estimatedWait,
            'current_ticket' => $currentTicket,
            'cooking_count' => $cookingCount,
            'ready_count' => $readyCount,
            'average_cook_time' => (float) ($avgCook ?: 0.00),
        ];
    }

    /**
     * Calculate Admin Dashboard statistics.
     */
    public function getAdminDashboardStats(): array
    {
        $today = Carbon::today();

        $ticketsToday = KitchenTicket::query()->whereDate('created_at', $today)->count();
        $cooking = KitchenTicket::query()->whereDate('created_at', $today)->where('status', 'cooking')->count();
        $ready = KitchenTicket::query()->whereDate('created_at', $today)->where('status', 'ready')->count();
        $served = KitchenTicket::query()->whereDate('created_at', $today)->where('status', 'served')->count();
        $cancelled = KitchenTicket::query()->whereDate('created_at', $today)->where('status', 'cancelled')->count();

        $avgCook = KitchenTicket::query()
            ->whereDate('created_at', $today)
            ->whereNotNull('started_at')
            ->whereNotNull('finished_at')
            ->get()
            ->avg(function ($t) {
                return $t->started_at->diffInMinutes($t->finished_at);
            });

        $avgWait = KitchenTicket::query()
            ->whereDate('created_at', $today)
            ->whereNotNull('finished_at')
            ->get()
            ->avg(function ($t) {
                return $t->created_at->diffInMinutes($t->finished_at);
            });

        $topVendors = DB::table('kitchen_tickets')
            ->join('vendors', 'kitchen_tickets.vendor_id', '=', 'vendors.id')
            ->whereDate('kitchen_tickets.created_at', $today)
            ->select('vendors.name', DB::raw('count(kitchen_tickets.id) as ticket_count'))
            ->groupBy('vendors.id', 'vendors.name')
            ->orderByDesc('ticket_count')
            ->limit(5)
            ->get();

        $topStations = DB::table('kitchen_ticket_items')
            ->join('kitchen_tickets', 'kitchen_ticket_items.ticket_id', '=', 'kitchen_tickets.id')
            ->join('vendor_menu_station', 'kitchen_ticket_items.vendor_menu_id', '=', 'vendor_menu_station.vendor_menu_id')
            ->join('kitchen_stations', 'vendor_menu_station.kitchen_station_id', '=', 'kitchen_stations.id')
            ->whereDate('kitchen_tickets.created_at', $today)
            ->select('kitchen_stations.name', DB::raw('count(kitchen_ticket_items.id) as item_count'))
            ->groupBy('kitchen_stations.id', 'kitchen_stations.name')
            ->orderByDesc('item_count')
            ->limit(5)
            ->get();

        return [
            'tickets_today' => $ticketsToday,
            'cooking' => $cooking,
            'ready' => $ready,
            'served' => $served,
            'cancelled' => $cancelled,
            'average_cook_time' => (float) ($avgCook ?: 0.00),
            'average_waiting_time' => (float) ($avgWait ?: 0.00),
            'top_busy_vendors' => $topVendors,
            'top_busy_stations' => $topStations,
        ];
    }
}
