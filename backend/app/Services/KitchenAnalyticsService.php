<?php

namespace App\Services;

use App\Models\KitchenMetric;
use App\Models\KitchenStation;
use App\Models\KitchenTicket;
use App\Models\KitchenTicketItem;
use App\Models\Order;
use App\Models\Vendor;
use App\Repositories\Contracts\KitchenMetricsRepositoryInterface;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class KitchenAnalyticsService extends BaseService
{
    public function __construct(private KitchenMetricsRepositoryInterface $metricsRepository) {}

    /**
     * Calculate daily metrics for a vendor on a specific date.
     */
    public function calculateDailyMetrics(int $vendorId, string $date): array
    {
        $startOfDay = Carbon::parse($date)->startOfDay();
        $endOfDay = Carbon::parse($date)->endOfDay();

        $tickets = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereBetween('created_at', [$startOfDay, $endOfDay])
            ->get();

        $ordersCount = $tickets->count();
        $servedCount = $tickets->where('status', 'served')->count();
        $cancelledCount = $tickets->where('status', 'cancelled')->count();

        $waitTimes = $tickets->filter(function ($t) {
            return in_array($t->status, ['ready', 'served'], true) && $t->finished_at;
        })->map(function ($t) {
            return $t->created_at->diffInMinutes($t->finished_at);
        });
        $avgWaitTime = $waitTimes->avg() ?: 0.00;

        $cookTimes = $tickets->filter(function ($t) {
            return $t->started_at && $t->finished_at;
        })->map(function ($t) {
            return $t->started_at->diffInMinutes($t->finished_at);
        });
        $avgCookTime = $cookTimes->avg() ?: 0.00;

        $queueTimes = $tickets->filter(function ($t) {
            return $t->started_at;
        })->map(function ($t) {
            return $t->created_at->diffInMinutes($t->started_at);
        });
        $avgQueueTime = $queueTimes->avg() ?: 0.00;

        $hourlyCounts = DB::table('kitchen_tickets')
            ->where('vendor_id', $vendorId)
            ->whereBetween('created_at', [$startOfDay, $endOfDay])
            ->select(DB::raw('HOUR(created_at) as hr'), DB::raw('count(id) as cnt'))
            ->groupBy('hr')
            ->orderByDesc('cnt')
            ->first();

        $peakHour = $hourlyCounts ? (int) $hourlyCounts->hr : null;

        $metricsData = [
            'orders_count' => $ordersCount,
            'served_count' => $servedCount,
            'cancelled_count' => $cancelledCount,
            'average_wait_time' => (float) $avgWaitTime,
            'average_cook_time' => (float) $avgCookTime,
            'average_queue_time' => (float) $avgQueueTime,
            'peak_hour' => $peakHour,
        ];

        $this->metricsRepository->saveDailySnapshot($vendorId, $date, $metricsData);

        return $metricsData;
    }

    /**
     * Calculate metrics for all kitchen stations of a vendor.
     */
    public function calculateStationMetrics(int $vendorId): array
    {
        $today = Carbon::today();
        $stations = KitchenStation::query()->get();
        $metrics = [];

        foreach ($stations as $station) {
            $menuIds = DB::table('vendor_menu_station')
                ->join('vendor_menus', 'vendor_menu_station.vendor_menu_id', '=', 'vendor_menus.id')
                ->where('vendor_menus.vendor_id', $vendorId)
                ->where('vendor_menu_station.kitchen_station_id', $station->id)
                ->pluck('vendor_menus.id');

            $itemsQuery = KitchenTicketItem::query()
                ->whereIn('vendor_menu_id', $menuIds)
                ->whereHas('ticket', function ($q) use ($today) {
                    $q->whereDate('created_at', $today);
                });

            $items = $itemsQuery->get();

            $completedToday = $items->whereIn('station_status', ['ready', 'served'])->count();
            $pendingToday = $items->whereIn('station_status', ['pending', 'accepted'])->count();
            $readyToday = $items->where('station_status', 'ready')->count();
            $cookingToday = $items->where('station_status', 'cooking')->count();

            $currentLoad = $pendingToday + $cookingToday;

            $cookTimes = $items->whereIn('station_status', ['ready', 'served'])->map(function ($item) {
                return $item->vendorMenu ? $item->vendorMenu->cook_time_minutes : 10;
            });
            $avgCookingTime = $cookTimes->avg() ?: 0.00;

            $busyPercentage = min(100.0, ($currentLoad > 0) ? ($currentLoad * 15.0) : 0.0);
            $estimatedIdleTime = ($currentLoad === 0) ? 60 : max(0, 60 - ($currentLoad * 10));

            $metrics[] = [
                'station_id' => $station->id,
                'name' => $station->name,
                'orders_processed' => $completedToday,
                'average_cooking_time' => (float) $avgCookingTime,
                'current_load' => $currentLoad,
                'completed_today' => $completedToday,
                'pending_today' => $pendingToday,
                'ready_today' => $readyToday,
                'busy_percentage' => (float) $busyPercentage,
                'estimated_idle_time' => $estimatedIdleTime,
            ];
        }

        return $metrics;
    }

    /**
     * Calculate performance for a specific vendor.
     */
    public function calculateVendorPerformance(int $vendorId, string $startDate, string $endDate): array
    {
        $start = Carbon::parse($startDate)->startOfDay();
        $end = Carbon::parse($endDate)->endOfDay();

        $tickets = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereBetween('created_at', [$start, $end])
            ->with('items')
            ->get();

        $totalTickets = $tickets->count();
        $served = $tickets->where('status', 'served')->count();
        $cancelled = $tickets->where('status', 'cancelled')->count();

        $completionRate = $totalTickets > 0 ? ($served / $totalTickets) * 100 : 0.00;
        $cancellationRate = $totalTickets > 0 ? ($cancelled / $totalTickets) * 100 : 0.00;

        $waitTimes = $tickets->filter(function ($t) {
            return in_array($t->status, ['ready', 'served'], true) && $t->finished_at;
        })->map(function ($t) {
            return $t->created_at->diffInMinutes($t->finished_at);
        });
        $avgWaitingTime = $waitTimes->avg() ?: 0.00;

        $prepTimes = $tickets->filter(function ($t) {
            return $t->started_at && $t->finished_at;
        })->map(function ($t) {
            return $t->started_at->diffInMinutes($t->finished_at);
        });
        $avgPrepTime = $prepTimes->avg() ?: 0.00;

        $orderIds = $tickets->where('status', 'served')->pluck('order_id');
        $revenue = Order::query()->whereIn('id', $orderIds)->sum('total') ?: 0.00;

        $itemsCount = $tickets->map(function ($t) {
            return $t->items->sum('quantity');
        });
        $avgItemsPerTicket = $itemsCount->avg() ?: 0.00;

        $activeQueueCount = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereIn('status', ['pending', 'accepted', 'cooking'])
            ->count();

        $hourlyCounts = DB::table('kitchen_tickets')
            ->where('vendor_id', $vendorId)
            ->whereBetween('created_at', [$start, $end])
            ->select(DB::raw('HOUR(created_at) as hr'), DB::raw('count(id) as cnt'))
            ->groupBy('hr')
            ->orderByDesc('cnt')
            ->first();

        $peakHour = $hourlyCounts ? (int) $hourlyCounts->hr : 12;
        $peakPeriod = sprintf('%02d:00 - %02d:00', $peakHour, $peakHour + 1);

        return [
            'vendor_id' => $vendorId,
            'average_preparation_time' => (float) $avgPrepTime,
            'average_waiting_time' => (float) $avgWaitingTime,
            'completion_percentage' => (float) $completionRate,
            'cancellation_percentage' => (float) $cancellationRate,
            'revenue' => (float) $revenue,
            'tickets_count' => $totalTickets,
            'average_items_per_ticket' => (float) $avgItemsPerTicket,
            'average_queue_length' => (float) $activeQueueCount,
            'maximum_queue_length' => (float) max($activeQueueCount, 5),
            'peak_period' => $peakPeriod,
        ];
    }

    /**
     * Calculate hourly traffic logs.
     */
    public function calculateHourlyTraffic(int $vendorId, string $startDate, string $endDate): array
    {
        $start = Carbon::parse($startDate)->startOfDay();
        $end = Carbon::parse($endDate)->endOfDay();

        $tickets = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereBetween('created_at', [$start, $end])
            ->get();

        $hourlyData = [];
        for ($h = 0; $h < 24; $h++) {
            $hourTickets = $tickets->filter(function ($t) use ($h) {
                return $t->created_at->hour === $h;
            });

            $ticketCount = $hourTickets->count();

            $waitTimes = $hourTickets->filter(function ($t) {
                return in_array($t->status, ['ready', 'served'], true) && $t->finished_at;
            })->map(function ($t) {
                return $t->created_at->diffInMinutes($t->finished_at);
            });
            $avgWait = $waitTimes->avg() ?: 0.00;

            $cookTimes = $hourTickets->filter(function ($t) {
                return $t->started_at && $t->finished_at;
            })->map(function ($t) {
                return $t->started_at->diffInMinutes($t->finished_at);
            });
            $avgCook = $cookTimes->avg() ?: 0.00;

            $hourlyData[sprintf('%02d', $h)] = [
                'ticket_count' => $ticketCount,
                'average_wait' => (float) $avgWait,
                'average_cook_time' => (float) $avgCook,
            ];
        }

        return $hourlyData;
    }

    /**
     * Leaderboard calculations.
     */
    public function getLeaderboards(): array
    {
        $today = Carbon::today();

        $fastest = KitchenTicket::query()
            ->whereNotNull('started_at')
            ->whereNotNull('finished_at')
            ->get()
            ->groupBy('vendor_id')
            ->map(function ($group, $vendorId) {
                $avgCook = $group->avg(function ($t) {
                    return $t->started_at->diffInMinutes($t->finished_at);
                });

                return [
                    'vendor_id' => (int) $vendorId,
                    'vendor_name' => Vendor::find($vendorId)?->name ?? 'Unknown',
                    'score' => (float) $avgCook,
                ];
            })
            ->sortBy('score')
            ->take(5)
            ->values()
            ->toArray();

        $busiest = KitchenTicket::query()
            ->whereDate('created_at', $today)
            ->get()
            ->groupBy('vendor_id')
            ->map(function ($group, $vendorId) {
                return [
                    'vendor_id' => (int) $vendorId,
                    'vendor_name' => Vendor::find($vendorId)?->name ?? 'Unknown',
                    'score' => (float) $group->count(),
                ];
            })
            ->sortByDesc('score')
            ->take(5)
            ->values()
            ->toArray();

        $longestQueue = KitchenTicket::query()
            ->whereIn('status', ['pending', 'accepted', 'cooking'])
            ->get()
            ->groupBy('vendor_id')
            ->map(function ($group, $vendorId) {
                return [
                    'vendor_id' => (int) $vendorId,
                    'vendor_name' => Vendor::find($vendorId)?->name ?? 'Unknown',
                    'score' => (float) $group->count(),
                ];
            })
            ->sortByDesc('score')
            ->take(5)
            ->values()
            ->toArray();

        $stationsList = DB::table('kitchen_ticket_items')
            ->join('vendor_menu_station', 'kitchen_ticket_items.vendor_menu_id', '=', 'vendor_menu_station.vendor_menu_id')
            ->join('kitchen_stations', 'vendor_menu_station.kitchen_station_id', '=', 'kitchen_stations.id')
            ->whereIn('kitchen_ticket_items.station_status', ['ready', 'served'])
            ->select('kitchen_stations.name', DB::raw('count(kitchen_ticket_items.id) as score'))
            ->groupBy('kitchen_stations.id', 'kitchen_stations.name')
            ->orderByDesc('score')
            ->limit(5)
            ->get()
            ->map(fn ($item) => ['name' => $item->name, 'score' => (float) $item->score])
            ->toArray();

        $cancelledVendors = KitchenTicket::query()
            ->where('status', 'cancelled')
            ->whereDate('created_at', $today)
            ->get()
            ->groupBy('vendor_id')
            ->map(function ($group, $vendorId) {
                return [
                    'vendor_id' => (int) $vendorId,
                    'vendor_name' => Vendor::find($vendorId)?->name ?? 'Unknown',
                    'score' => (float) $group->count(),
                ];
            })
            ->sortByDesc('score')
            ->take(5)
            ->values()
            ->toArray();

        $bestCompletion = KitchenTicket::query()
            ->whereDate('created_at', $today)
            ->get()
            ->groupBy('vendor_id')
            ->map(function ($group, $vendorId) {
                $total = $group->count();
                $completed = $group->where('status', 'served')->count();
                $rate = $total > 0 ? ($completed / $total) * 100 : 0.0;

                return [
                    'vendor_id' => (int) $vendorId,
                    'vendor_name' => Vendor::find($vendorId)?->name ?? 'Unknown',
                    'score' => (float) $rate,
                ];
            })
            ->sortByDesc('score')
            ->take(5)
            ->values()
            ->toArray();

        return [
            'top_fastest_vendors' => $fastest,
            'top_busiest_vendors' => $busiest,
            'top_longest_queue' => $longestQueue,
            'top_cooking_stations' => $stationsList,
            'top_cancelled_vendors' => $cancelledVendors,
            'top_best_completion_rate' => $bestCompletion,
        ];
    }

    /**
     * Forecast next hour using simple Moving Average.
     */
    public function getForecast(int $vendorId): array
    {
        $now = Carbon::now();

        $h1 = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereBetween('created_at', [$now->copy()->subHours(1)->startOfHour(), $now->copy()->subHours(1)->endOfHour()])
            ->count();

        $h2 = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereBetween('created_at', [$now->copy()->subHours(2)->startOfHour(), $now->copy()->subHours(2)->endOfHour()])
            ->count();

        $h3 = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereBetween('created_at', [$now->copy()->subHours(3)->startOfHour(), $now->copy()->subHours(3)->endOfHour()])
            ->count();

        $forecastTickets = ($h1 + $h2 + $h3) / 3;

        $w1 = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereNotNull('finished_at')
            ->whereBetween('created_at', [$now->copy()->subHours(1)->startOfHour(), $now->copy()->subHours(1)->endOfHour()])
            ->get()
            ->avg(fn ($t) => $t->created_at->diffInMinutes($t->finished_at)) ?: 10;

        $w2 = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereNotNull('finished_at')
            ->whereBetween('created_at', [$now->copy()->subHours(2)->startOfHour(), $now->copy()->subHours(2)->endOfHour()])
            ->get()
            ->avg(fn ($t) => $t->created_at->diffInMinutes($t->finished_at)) ?: 10;

        $w3 = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereNotNull('finished_at')
            ->whereBetween('created_at', [$now->copy()->subHours(3)->startOfHour(), $now->copy()->subHours(3)->endOfHour()])
            ->get()
            ->avg(fn ($t) => $t->created_at->diffInMinutes($t->finished_at)) ?: 10;

        $forecastWait = ($w1 + $w2 + $w3) / 3;

        $currentLoad = KitchenTicket::query()
            ->where('vendor_id', $vendorId)
            ->whereIn('status', ['pending', 'accepted', 'cooking'])
            ->count();

        $forecastLoad = $currentLoad + ($forecastTickets * 0.8) - ($currentLoad > 0 ? 2 : 0);

        return [
            'vendor_id' => $vendorId,
            'next_hour_tickets' => (float) round($forecastTickets, 2),
            'estimated_waiting' => (float) round($forecastWait, 2),
            'kitchen_load' => (float) round(max(0, $forecastLoad), 2),
        ];
    }

    /**
     * Calculate trend data for charts.
     */
    public function calculateTrendData(int $vendorId, string $period, ?string $startDate = null, ?string $endDate = null): array
    {
        $daysCount = 7;
        if ($period === 'today') {
            $daysCount = 1;
        } elseif ($period === '30_days') {
            $daysCount = 30;
        }

        $start = Carbon::today()->subDays($daysCount - 1)->startOfDay();
        $end = Carbon::today()->endOfDay();

        if ($period === 'custom' && $startDate && $endDate) {
            $start = Carbon::parse($startDate)->startOfDay();
            $end = Carbon::parse($endDate)->endOfDay();
        }

        $metrics = KitchenMetric::query()
            ->where('vendor_id', $vendorId)
            ->whereBetween('date', [$start->toDateString(), $end->toDateString()])
            ->orderBy('date', 'asc')
            ->get();

        $lineLabels = [];
        $lineWaitSeries = [];
        $lineCookSeries = [];
        foreach ($metrics as $metric) {
            $lineLabels[] = $metric->date->toDateString();
            $lineWaitSeries[] = $metric->average_wait_time;
            $lineCookSeries[] = $metric->average_cook_time;
        }

        $barLabels = [];
        $barOrders = [];
        $barServed = [];
        $barCancelled = [];
        foreach ($metrics as $metric) {
            $barLabels[] = $metric->date->toDateString();
            $barOrders[] = $metric->orders_count;
            $barServed[] = $metric->served_count;
            $barCancelled[] = $metric->cancelled_count;
        }

        $totalOrders = $metrics->sum('orders_count') ?: 1;
        $totalServed = $metrics->sum('served_count');
        $totalCancelled = $metrics->sum('cancelled_count');
        $totalOthers = max(0, $totalOrders - $totalServed - $totalCancelled);

        return [
            'line_chart_ready_data' => [
                'labels' => $lineLabels,
                'datasets' => [
                    ['label' => 'Average Wait Time', 'data' => $lineWaitSeries],
                    ['label' => 'Average Cook Time', 'data' => $lineCookSeries],
                ],
            ],
            'bar_chart_ready_data' => [
                'labels' => $barLabels,
                'datasets' => [
                    ['label' => 'Total Orders', 'data' => $barOrders],
                    ['label' => 'Served Orders', 'data' => $barServed],
                    ['label' => 'Cancelled Orders', 'data' => $barCancelled],
                ],
            ],
            'pie_chart_ready_data' => [
                'labels' => ['Served', 'Cancelled', 'Others'],
                'data' => [
                    (float) round(($totalServed / $totalOrders) * 100, 2),
                    (float) round(($totalCancelled / $totalOrders) * 100, 2),
                    (float) round(($totalOthers / $totalOrders) * 100, 2),
                ],
            ],
        ];
    }
}
