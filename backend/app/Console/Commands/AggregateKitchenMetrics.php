<?php

namespace App\Console\Commands;

use App\Models\Vendor;
use App\Services\KitchenAnalyticsService;
use Carbon\Carbon;
use Illuminate\Console\Command;

class AggregateKitchenMetrics extends Command
{
    protected $signature = 'kitchen:metrics';

    protected $description = 'Aggregates daily kitchen metrics snapshots for all vendors';

    public function handle(KitchenAnalyticsService $analyticsService)
    {
        $this->info('Starting kitchen metrics aggregation...');

        $vendors = Vendor::query()->get();
        $date = Carbon::today()->toDateString();

        foreach ($vendors as $vendor) {
            $this->info("Aggregating metrics for Vendor: {$vendor->name} (ID: {$vendor->id}) on {$date}");

            try {
                $metrics = $analyticsService->calculateDailyMetrics($vendor->id, $date);
                $this->info("Completed: Orders: {$metrics['orders_count']}, Served: {$metrics['served_count']}, Cancelled: {$metrics['cancelled_count']}");
            } catch (\Exception $e) {
                $this->error("Failed to aggregate metrics for Vendor ID {$vendor->id}: ".$e->getMessage());
            }
        }

        $this->info('Kitchen metrics aggregation completed successfully!');

        return Command::SUCCESS;
    }
}
