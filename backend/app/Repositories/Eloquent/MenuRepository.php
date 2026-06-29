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
        return $this->model->where('name', 'like', "%{$query}%")
            ->where('is_available', true)
            ->get();
    }

    public function getByCategory(int $categoryId)
    {
        return $this->model->where('category_id', $categoryId)->get();
    }

    public function getByTaste(int $tasteId)
    {
        return $this->model->whereHas('tasteTags', function($q) use ($tasteId) {
            $q->where('taste_tags.id', $tasteId);
        })->get();
    }

    public function getByBudget(float $maxPrice)
    {
        return $this->model->where('price', '<=', $maxPrice)->get();
    }

    public function getByCookTime(int $maxMinutes)
    {
        return $this->model->where('cook_time', '<=', $maxMinutes)->get();
    }
}
