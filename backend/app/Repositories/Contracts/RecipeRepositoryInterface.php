<?php

namespace App\Repositories\Contracts;

interface RecipeRepositoryInterface extends BaseRepositoryInterface
{
    public function getRecipesForFood(int $foodId);

    public function getActiveRecipeForFood(int $foodId);

    public function getRecipeWithIngredients(int $recipeId);
}
