<?php

namespace App\Repositories\Eloquent;

use App\Models\Vendor;
use App\Repositories\Contracts\VendorRepositoryInterface;

class VendorRepository extends BaseRepository implements VendorRepositoryInterface
{
    public function __construct(Vendor $model)
    {
        parent::__construct($model);
    }

    public function search(string $query)
    {
        return $this->model->where('shop_name', 'like', "%{$query}%")
            ->where('is_active', true)
            ->get();
    }

    public function getPopular(int $limit = 5)
    {
        // Simple implementation: sort by latest or implement rating logic
        return $this->model->where('is_active', true)
            ->withCount('menus')
            ->orderBy('menus_count', 'desc')
            ->limit($limit)
            ->get();
    }
}
