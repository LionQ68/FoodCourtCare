<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\AnalyticsService;
use Carbon\Carbon;
use Illuminate\Http\Request;

class AnalyticsController extends Controller
{
    public function __construct(private AnalyticsService $analyticsService) {}

    public function dashboard()
    {
        return response()->json([
            'success' => true,
            'data' => $this->analyticsService->getDashboardOverview(),
        ]);
    }

    public function sales(Request $request)
    {
        $startDate = $request->query('start_date', Carbon::now()->subDays(30)->toDateString());
        $endDate = $request->query('end_date', Carbon::now()->toDateString());

        return response()->json([
            'success' => true,
            'data' => $this->analyticsService->getSalesAnalytics($startDate, $endDate),
        ]);
    }

    public function vendors(Request $request)
    {
        $vendorId = (int) $request->query('vendor_id', 1);
        $startDate = $request->query('start_date', Carbon::now()->subDays(30)->toDateString());
        $endDate = $request->query('end_date', Carbon::now()->toDateString());

        return response()->json([
            'success' => true,
            'data' => $this->analyticsService->getVendorAnalytics($vendorId, $startDate, $endDate),
        ]);
    }

    public function orders(Request $request)
    {
        $startDate = $request->query('start_date', Carbon::now()->subDays(30)->toDateString());
        $endDate = $request->query('end_date', Carbon::now()->toDateString());

        return response()->json([
            'success' => true,
            'data' => $this->analyticsService->getSalesAnalytics($startDate, $endDate),
        ]);
    }

    public function inventory()
    {
        return response()->json([
            'success' => true,
            'data' => $this->analyticsService->getInventoryAnalytics(),
        ]);
    }

    public function reviews()
    {
        return response()->json([
            'success' => true,
            'data' => $this->analyticsService->getReviewAnalytics(),
        ]);
    }

    public function payments(Request $request)
    {
        $startDate = $request->query('start_date', Carbon::now()->subDays(30)->toDateString());
        $endDate = $request->query('end_date', Carbon::now()->toDateString());

        return response()->json([
            'success' => true,
            'data' => $this->analyticsService->getSalesAnalytics($startDate, $endDate)['payment_method_distribution'],
        ]);
    }

    public function kitchen(Request $request)
    {
        $startDate = $request->query('start_date', Carbon::now()->subDays(30)->toDateString());
        $endDate = $request->query('end_date', Carbon::now()->toDateString());

        return response()->json([
            'success' => true,
            'data' => $this->analyticsService->getKitchenAnalytics($startDate, $endDate),
        ]);
    }

    public function recommendations()
    {
        return response()->json([
            'success' => true,
            'data' => $this->analyticsService->getRecommendationAnalytics(),
        ]);
    }

    // --- Reports ---
    public function reportSales(Request $request)
    {
        $startDate = $request->query('start_date', Carbon::now()->subDays(7)->toDateString());
        $endDate = $request->query('end_date', Carbon::now()->toDateString());
        $data = $this->analyticsService->getSalesAnalytics($startDate, $endDate);

        if ($request->query('export') === 'csv') {
            return $this->exportToCSV('sales_report', $data);
        }

        return response()->json(['success' => true, 'report_type' => 'sales', 'data' => $data]);
    }

    public function reportVendors(Request $request)
    {
        $vendorId = (int) $request->query('vendor_id', 1);
        $startDate = $request->query('start_date', Carbon::now()->subDays(7)->toDateString());
        $endDate = $request->query('end_date', Carbon::now()->toDateString());
        $data = $this->analyticsService->getVendorAnalytics($vendorId, $startDate, $endDate);

        return response()->json(['success' => true, 'report_type' => 'vendors', 'data' => $data]);
    }

    public function reportKitchen(Request $request)
    {
        $startDate = $request->query('start_date', Carbon::now()->subDays(7)->toDateString());
        $endDate = $request->query('end_date', Carbon::now()->toDateString());
        $data = $this->analyticsService->getKitchenAnalytics($startDate, $endDate);

        return response()->json(['success' => true, 'report_type' => 'kitchen', 'data' => $data]);
    }

    public function reportInventory()
    {
        $data = $this->analyticsService->getInventoryAnalytics();

        return response()->json(['success' => true, 'report_type' => 'inventory', 'data' => $data]);
    }

    private function exportToCSV(string $filename, array $data)
    {
        $headers = [
            'Content-type' => 'text/csv',
            'Content-Disposition' => "attachment; filename={$filename}.csv",
            'Pragma' => 'no-cache',
            'Cache-Control' => 'must-revalidate, post-check=0, pre-check=0',
            'Expires' => '0',
        ];

        $callback = function () use ($data) {
            $file = fopen('php://output', 'w');
            fputcsv($file, array_keys($data));
            fputcsv($file, array_map(fn ($v) => is_array($v) ? json_encode($v) : $v, array_values($data)));
            fclose($file);
        };

        return response()->stream($callback, 200, $headers);
    }
}
