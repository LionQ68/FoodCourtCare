<?php

namespace App\Repositories\Interfaces;

use App\Models\CustomerActivity;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Pagination\LengthAwarePaginator;

interface CustomerActivityRepositoryInterface
{
    public function log(int $userId, string $type, array $payload = [], array $meta = []): CustomerActivity;

    public function getTimeline(int $userId, int $perPage = 20): LengthAwarePaginator;

    public function getRecentByType(int $userId, string $type, int $days = 30): Collection;

    public function countByType(int $userId, string $type, int $days = 30): int;
}
