<?php

namespace App\Repositories;

use App\Models\CustomerActivity;
use App\Repositories\Interfaces\CustomerActivityRepositoryInterface;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Pagination\LengthAwarePaginator;

class CustomerActivityRepository implements CustomerActivityRepositoryInterface
{
    public function log(int $userId, string $type, array $payload = [], array $meta = []): CustomerActivity
    {
        return CustomerActivity::create([
            'user_id' => $userId,
            'activity_type' => $type,
            'payload' => $payload,
            'ip_address' => $meta['ip_address'] ?? null,
            'device' => $meta['device'] ?? null,
            'platform' => $meta['platform'] ?? null,
            'created_at' => now(),
        ]);
    }

    public function getTimeline(int $userId, int $perPage = 20): LengthAwarePaginator
    {
        return CustomerActivity::where('user_id', $userId)
            ->orderBy('created_at', 'desc')
            ->paginate($perPage);
    }

    public function getRecentByType(int $userId, string $type, int $days = 30): Collection
    {
        return CustomerActivity::where('user_id', $userId)
            ->where('activity_type', $type)
            ->where('created_at', '>=', Carbon::now()->subDays($days))
            ->get();
    }

    public function countByType(int $userId, string $type, int $days = 30): int
    {
        return $this->getRecentByType($userId, $type, $days)->count();
    }
}
