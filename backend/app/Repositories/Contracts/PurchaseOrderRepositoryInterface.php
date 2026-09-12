<?php

namespace App\Repositories\Contracts;

interface PurchaseOrderRepositoryInterface extends BaseRepositoryInterface
{
    public function getWithItems(int $id);
}
