<?php

namespace App\Repositories;

use App\Models\CustomerProfile;
use App\Repositories\Interfaces\CustomerProfileRepositoryInterface;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;

class CustomerProfileRepository implements CustomerProfileRepositoryInterface
{
    public function findByUserId(int $userId): ?CustomerProfile
    {
        return CustomerProfile::where('user_id', $userId)->first();
    }

    public function createOrUpdate(int $userId, array $data): CustomerProfile
    {
        return CustomerProfile::updateOrCreate(
            ['user_id' => $userId],
            $data
        );
    }

    public function getByLoyaltyLevel(string $level, int $perPage = 15): LengthAwarePaginator
    {
        return CustomerProfile::where('loyalty_level', $level)
            ->with('user')
            ->paginate($perPage);
    }

    public function getDashboardStats(): array
    {
        $now = Carbon::now();
        $startOfMonth = $now->copy()->startOfMonth();
        $thirtyDaysAgo = $now->copy()->subDays(30);
        $ninetyDaysAgo = $now->copy()->subDays(90);

        $totalCustomers = CustomerProfile::count();

        $newCustomersThisMonth = CustomerProfile::where('created_at', '>=', $startOfMonth)->count();

        $activeCustomers = CustomerProfile::where('last_order_at', '>=', $thirtyDaysAgo)->count();

        $inactiveCustomers = CustomerProfile::where(function ($q) use ($ninetyDaysAgo) {
            $q->whereNull('last_order_at')
                ->orWhere('last_order_at', '<', $ninetyDaysAgo);
        })->count();

        $vipCustomers = CustomerProfile::whereIn('loyalty_level', ['gold', 'platinum', 'diamond'])->count();

        $avgOrderValue = CustomerProfile::avg('average_order_value') ?? 0;

        $avgLifetimeValue = CustomerProfile::avg('lifetime_spending') ?? 0;

        $loyaltyDistribution = $this->getLoyaltyDistribution();

        return [
            'total_customers' => $totalCustomers,
            'new_customers_this_month' => $newCustomersThisMonth,
            'active_customers' => $activeCustomers,
            'inactive_customers' => $inactiveCustomers,
            'vip_customers' => $vipCustomers,
            'average_order_value' => round((float) $avgOrderValue, 2),
            'average_lifetime_value' => round((float) $avgLifetimeValue, 2),
            'loyalty_distribution' => $loyaltyDistribution,
        ];
    }

    public function getTopSpenders(int $limit = 10): Collection
    {
        return CustomerProfile::orderBy('lifetime_spending', 'desc')
            ->with('user')
            ->limit($limit)
            ->get();
    }

    public function getBySegment(string $segment): Collection
    {
        return CustomerProfile::whereRaw(
            'JSON_CONTAINS(segments, ?)',
            [json_encode($segment)]
        )->with('user')->get();
    }

    public function getLoyaltyDistribution(): array
    {
        return CustomerProfile::select('loyalty_level', DB::raw('count(*) as count'))
            ->groupBy('loyalty_level')
            ->pluck('count', 'loyalty_level')
            ->toArray();
    }
}
