<?php

namespace App\Repositories\Contracts;

interface InventoryRepositoryInterface extends BaseRepositoryInterface
{
    public function getStock(int $warehouseId, int $ingredientId);

    public function updateOrCreateStock(int $warehouseId, int $ingredientId, array $data);
}
