<?php

namespace App\Repositories\Eloquent;

use App\Models\Recipe;
use App\Repositories\Contracts\RecipeRepositoryInterface;

class RecipeRepository extends BaseRepository implements RecipeRepositoryInterface
{
    public function __construct(Recipe $model)
    {
        parent::__construct($model);
    }

    public function getRecipesForFood(int $foodId)
    {
        return $this->model->newQuery()
            ->where('food_id', $foodId)
            ->with(['ingredients.ingredient'])
            ->get();
    }

    public function getActiveRecipeForFood(int $foodId)
    {
        return $this->model->newQuery()
            ->where('food_id', $foodId)
            ->where('is_active', true)
            ->with(['ingredients.ingredient'])
            ->first();
    }

    public function getRecipeWithIngredients(int $recipeId)
    {
        return $this->model->newQuery()
            ->with(['ingredients.ingredient'])
            ->findOrFail($recipeId);
    }
}
