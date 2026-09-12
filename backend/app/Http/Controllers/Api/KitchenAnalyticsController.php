<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\KitchenAnalyticsRequest;
use App\Http\Resources\ForecastResource;
use App\Http\Resources\HourlyAnalyticsResource;
use App\Http\Resources\KitchenMetricsResource;
use App\Http\Resources\StationPerformanceResource;
use App\Http\Resources\TrendAnalyticsResource;
use App\Http\Resources\VendorPerformanceResource;
use App\Models\Order;
use App\Models\Vendor;
use App\Services\KitchenAnalyticsService;
use Carbon\Carbon;
use Illuminate\Support\Facades\Cache;

class KitchenAnalyticsController extends Controller
{
    public function __construct(private KitchenAnalyticsService $analyticsService) {}

    private function getVendorId(KitchenAnalyticsRequest $request): int
    {
        if ($request->has('vendor_id')) {
            return (int) $request->validated('vendor_id');
        }
        $firstVendor = Vendor::query()->first();

        return $firstVendor ? $firstVendor->id : 1;
    }

    private function getDates(KitchenAnalyticsRequest $request): array
    {
        $startDate = $request->input('start_date', Carbon::today()->subDays(6)->toDateString());
        $endDate = $request->input('end_date', Carbon::today()->toDateString());

        return [$startDate, $endDate];
    }

    public function kitchen(KitchenAnalyticsRequest $request)
    {
        $vendorId = $this->getVendorId($request);
        $date = $request->input('date', Carbon::today()->toDateString());

        $cacheKey = "analytics_kitchen_{$vendorId}_{$date}";
        $data = Cache::remember($cacheKey, 300, function () use ($vendorId, $date) {
            return $this->analyticsService->calculateDailyMetrics($vendorId, $date);
        });

        return new KitchenMetricsResource($data);
    }

    public function vendors(KitchenAnalyticsRequest $request)
    {
        $vendorId = $this->getVendorId($request);
        [$startDate, $endDate] = $this->getDates($request);

        $cacheKey = "analytics_vendors_{$vendorId}_{$startDate}_{$endDate}";
        $data = Cache::remember($cacheKey, 300, function () use ($vendorId, $startDate, $endDate) {
            return $this->analyticsService->calculateVendorPerformance($vendorId, $startDate, $endDate);
        });

        return new VendorPerformanceResource($data);
    }

    public function stations(KitchenAnalyticsRequest $request)
    {
        $vendorId = $this->getVendorId($request);

        $cacheKey = "analytics_stations_{$vendorId}";
        $data = Cache::remember($cacheKey, 300, function () use ($vendorId) {
            return $this->analyticsService->calculateStationMetrics($vendorId);
        });

        return StationPerformanceResource::collection($data);
    }

    public function hourly(KitchenAnalyticsRequest $request)
    {
        $vendorId = $this->getVendorId($request);
        [$startDate, $endDate] = $this->getDates($request);

        $cacheKey = "analytics_hourly_{$vendorId}_{$startDate}_{$endDate}";
        $data = Cache::remember($cacheKey, 300, function () use ($vendorId, $startDate, $endDate) {
            return $this->analyticsService->calculateHourlyTraffic($vendorId, $startDate, $endDate);
        });

        return new HourlyAnalyticsResource($data);
    }

    public function trends(KitchenAnalyticsRequest $request)
    {
        $vendorId = $this->getVendorId($request);
        $period = $request->input('period', '7_days');
        [$startDate, $endDate] = $this->getDates($request);

        $cacheKey = "analytics_trends_{$vendorId}_{$period}_{$startDate}_{$endDate}";
        $data = Cache::remember($cacheKey, 300, function () use ($vendorId, $period, $startDate, $endDate) {
            return $this->analyticsService->calculateTrendData($vendorId, $period, $startDate, $endDate);
        });

        return new TrendAnalyticsResource($data);
    }

    public function forecast(KitchenAnalyticsRequest $request)
    {
        $vendorId = $this->getVendorId($request);

        $cacheKey = "analytics_forecast_{$vendorId}";
        $data = Cache::remember($cacheKey, 300, function () use ($vendorId) {
            return $this->analyticsService->getForecast($vendorId);
        });

        return new ForecastResource($data);
    }

    public function vendorAnalytics(KitchenAnalyticsRequest $request)
    {
        $vendor = $request->user()->vendors()->first();
        if (! $vendor) {
            abort(403, 'ผู้ใช้นี้ไม่ได้รับอนุญาตให้ดูข้อมูลวิเคราะห์ร้านค้า');
        }

        $date = Carbon::today()->toDateString();
        $cacheKey = "analytics_vendor_self_{$vendor->id}_{$date}";

        if ($request->boolean('refresh')) {
            Cache::forget($cacheKey);
        }

        $data = Cache::remember($cacheKey, 30, function () use ($vendor, $date) {
            $daily = $this->analyticsService->calculateDailyMetrics($vendor->id, $date);
            $stations = $this->analyticsService->calculateStationMetrics($vendor->id);
            $perf = $this->analyticsService->calculateVendorPerformance($vendor->id, $date, $date);
            $forecast = $this->analyticsService->getForecast($vendor->id);

            // Compute order metrics directly from Order table
            $ordersQuery = Order::query()->where('vendor_id', $vendor->id);
            $totalOrders = (clone $ordersQuery)->count();
            $totalSales = (float) (clone $ordersQuery)->where('status', 'completed')->sum('total');

            $todayOrdersQuery = (clone $ordersQuery)->whereDate('created_at', $date);
            $todayOrders = $todayOrdersQuery->count();
            $todaySales = (float) (clone $todayOrdersQuery)->where('status', 'completed')->sum('total');

            $preparingCount = (clone $ordersQuery)->whereIn('status', ['paid', 'accepted', 'preparing', 'cooking'])->count();
            $completedToday = (clone $todayOrdersQuery)->where('status', 'completed')->count();
            $completedCount = (clone $ordersQuery)->where('status', 'completed')->count();

            // Enrich performance and daily with order fallbacks when tickets are 0 or less than orders
            if (($perf['revenue'] ?? 0) == 0) {
                $perf['revenue'] = $todaySales > 0 ? $todaySales : $totalSales;
            }
            $perf['tickets_count'] = max((int) ($perf['tickets_count'] ?? 0), $totalOrders);
            if (($perf['average_queue_length'] ?? 0) == 0 && $preparingCount > 0) {
                $perf['average_queue_length'] = (float) $preparingCount;
            }

            $daily['orders_count'] = max((int) ($daily['orders_count'] ?? 0), $todayOrders > 0 ? $todayOrders : $totalOrders);
            $daily['served_count'] = max((int) ($daily['served_count'] ?? 0), $completedToday > 0 ? $completedToday : $completedCount);

            return [
                'daily_metrics' => $daily,
                'station_performance' => $stations,
                'performance' => $perf,
                'forecast' => $forecast,
                'total_sales' => $todaySales > 0 ? $todaySales : $totalSales,
                'today_sales' => $todaySales,
                'all_time_sales' => $totalSales,
                'total_orders' => $totalOrders,
                'today_orders' => $todayOrders,
                'orders_count' => $totalOrders,
                'preparing_count' => $preparingCount,
                'completed_count' => $completedToday > 0 ? $completedToday : $completedCount,
                'all_time_completed' => $completedCount,
            ];
        });

        return response()->json(['data' => $data]);
    }

    public function leaderboards()
    {
        $cacheKey = 'analytics_leaderboards';
        $data = Cache::remember($cacheKey, 300, function () {
            return $this->analyticsService->getLeaderboards();
        });

        return response()->json(['data' => $data]);
    }
}
