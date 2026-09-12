<?php

namespace App\Repositories\Eloquent;

use App\Models\KitchenMetric;
use App\Repositories\Contracts\KitchenMetricsRepositoryInterface;

class KitchenMetricsRepository implements KitchenMetricsRepositoryInterface
{
    public function getDailySnapshot(int $vendorId, string $date): ?KitchenMetric
    {
        return KitchenMetric::query()
            ->where('vendor_id', $vendorId)
            ->where('date', $date)
            ->first();
    }

    public function saveDailySnapshot(int $vendorId, string $date, array $data): KitchenMetric
    {
        return KitchenMetric::query()->updateOrCreate(
            ['vendor_id' => $vendorId, 'date' => $date],
            $data
        );
    }

    public function getMetricsHistory(int $vendorId, string $startDate, string $endDate)
    {
        return KitchenMetric::query()
            ->where('vendor_id', $vendorId)
            ->whereBetween('date', [$startDate, $endDate])
            ->orderBy('date', 'asc')
            ->get();
    }
}
