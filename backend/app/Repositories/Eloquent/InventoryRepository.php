<?php

namespace App\Repositories\Eloquent;

use App\Models\InventoryItem;
use App\Repositories\Contracts\InventoryRepositoryInterface;

class InventoryRepository extends BaseRepository implements InventoryRepositoryInterface
{
    public function __construct(InventoryItem $model)
    {
        parent::__construct($model);
    }

    public function getStock(int $warehouseId, int $ingredientId)
    {
        return $this->model->newQuery()
            ->where('warehouse_id', $warehouseId)
            ->where('ingredient_id', $ingredientId)
            ->first();
    }

    public function updateOrCreateStock(int $warehouseId, int $ingredientId, array $data)
    {
        return $this->model->newQuery()->updateOrCreate(
            [
                'warehouse_id' => $warehouseId,
                'ingredient_id' => $ingredientId,
            ],
            $data
        );
    }
}
