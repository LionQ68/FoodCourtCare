<?php

namespace App\Repositories\Contracts;

interface VendorRepositoryInterface extends BaseRepositoryInterface
{
    public function search(string $query);

    public function getPopular(int $limit = 5);
}
