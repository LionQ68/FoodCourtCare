<?php

namespace App\Repositories\Eloquent;

use App\Models\Order;
use App\Repositories\Contracts\OrderRepositoryInterface;

class OrderRepository extends BaseRepository implements OrderRepositoryInterface
{
    public function __construct(Order $model)
    {
        parent::__construct($model);
    }

    public function getHistory(int $userId)
    {
        return $this->model->where('user_id', $userId)
            ->with(['items.menu', 'vendor'])
            ->orderBy('created_at', 'desc')
            ->get();
    }
}
