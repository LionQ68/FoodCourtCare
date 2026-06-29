<?php

namespace App\Repositories\Contracts;

use App\Models\Order;
use App\Models\Queue;
use App\Models\User;
use Illuminate\Database\Eloquent\Collection;

interface DashboardRepositoryInterface
{
    public function activeOrders(User $user, int $limit = 5): Collection;

    public function latestActiveOrder(User $user): ?Order;

    public function currentQueue(User $user): ?Queue;

    public function recommendedMenus(User $user, int $limit = 10): Collection;

    public function favoriteMenus(User $user, int $limit = 10): Collection;

    public function unreadNotifications(User $user, int $limit = 10): Collection;
}
