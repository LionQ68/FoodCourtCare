<?php

namespace App\Repositories\Interfaces;

use App\Models\CustomerProfile;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Pagination\LengthAwarePaginator;

interface CustomerProfileRepositoryInterface
{
    public function findByUserId(int $userId): ?CustomerProfile;

    public function createOrUpdate(int $userId, array $data): CustomerProfile;

    public function getByLoyaltyLevel(string $level, int $perPage = 15): LengthAwarePaginator;

    public function getDashboardStats(): array;

    public function getTopSpenders(int $limit = 10): Collection;

    public function getBySegment(string $segment): Collection;

    public function getLoyaltyDistribution(): array;
}
