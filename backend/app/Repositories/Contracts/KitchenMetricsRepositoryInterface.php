<?php

namespace App\Repositories\Contracts;

use App\Models\KitchenMetric;

interface KitchenMetricsRepositoryInterface
{
    public function getDailySnapshot(int $vendorId, string $date): ?KitchenMetric;

    public function saveDailySnapshot(int $vendorId, string $date, array $data): KitchenMetric;

    public function getMetricsHistory(int $vendorId, string $startDate, string $endDate);
}
