<?php

namespace App\Repositories\Contracts;

use App\Models\Category;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

interface CatalogRepositoryInterface
{
    public function activeCategories(int $perPage = 15): LengthAwarePaginator;

    public function categoryWithMenus(Category $category): Category;

    public function tasteTags(): Collection;
}
