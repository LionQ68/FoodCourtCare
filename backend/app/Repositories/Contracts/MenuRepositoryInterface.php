<?php

namespace App\Repositories\Contracts;

interface MenuRepositoryInterface extends BaseRepositoryInterface
{
    public function search(string $query);

    public function getByCategory(int $categoryId);

    public function getByTaste(int $tasteId);

    public function getByBudget(float $maxPrice);

    public function getByCookTime(int $maxMinutes);
}
