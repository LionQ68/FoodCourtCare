<?php

namespace App\Repositories\Eloquent;

use App\Models\Menu;
use App\Repositories\Contracts\MenuRepositoryInterface;

class MenuRepository extends BaseRepository implements MenuRepositoryInterface
{
    public function __construct(Menu $model)
    {
        parent::__construct($model);
    }

    public function search(string $query)
    {
        return $this->model->newQuery()
            ->whereHas('food', function ($q) use ($query) {
                $q->where('name', 'like', "%{$query}%");
            })
            ->where('is_available', true)
            ->with(['food.nutrition', 'food.activeRecipe.ingredients', 'vendor'])
            ->get();
    }

    public function getByCategory(int $categoryId)
    {
        return $this->model->newQuery()
            ->whereHas('food', function ($q) use ($categoryId) {
                $q->where('category_id', $categoryId);
            })
            ->with(['food.nutrition', 'food.activeRecipe.ingredients', 'vendor'])
            ->get();
    }

    public function getByTaste(int $tasteId)
    {
        return $this->model->newQuery()
            ->whereHas('tasteTags', function ($q) use ($tasteId) {
                $q->where('taste_tags.id', $tasteId);
            })
            ->with(['food.nutrition', 'food.activeRecipe.ingredients', 'vendor'])
            ->get();
    }

    public function getByBudget(float $maxPrice)
    {
        return $this->model->newQuery()
            ->where('price', '<=', $maxPrice)
            ->with(['food.nutrition', 'food.activeRecipe.ingredients', 'vendor'])
            ->get();
    }

    public function getByCookTime(int $maxMinutes)
    {
        return $this->model->newQuery()
            ->where('cook_time_minutes', '<=', $maxMinutes)
            ->with(['food.nutrition', 'food.activeRecipe.ingredients', 'vendor'])
            ->get();
    }
}
