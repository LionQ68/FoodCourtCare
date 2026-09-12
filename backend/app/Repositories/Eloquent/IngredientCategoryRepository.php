<?php

namespace App\Repositories\Eloquent;

use App\Models\IngredientCategory;
use App\Repositories\Contracts\IngredientCategoryRepositoryInterface;

class IngredientCategoryRepository extends BaseRepository implements IngredientCategoryRepositoryInterface
{
    public function __construct(IngredientCategory $model)
    {
        parent::__construct($model);
    }
}
