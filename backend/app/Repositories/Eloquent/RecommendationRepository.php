<?php

namespace App\Repositories\Eloquent;

use App\Models\Menu;
use App\Models\Recommendation;
use App\Models\User;
use App\Repositories\Contracts\RecommendationRepositoryInterface;
use App\Services\AllergenConflictService;
use Illuminate\Database\Eloquent\Collection;

class RecommendationRepository extends BaseRepository implements RecommendationRepositoryInterface
{
    private AllergenConflictService $allergenConflictService;

    public function __construct(Recommendation $model, ?AllergenConflictService $allergenConflictService = null)
    {
        parent::__construct($model);
        $this->allergenConflictService = $allergenConflictService ?? app(AllergenConflictService::class);
    }

    /**
     * Get base query for recommendation menus using the shared SQL safety pipeline.
     */
    private function getBaseRecommendationQuery(User $user)
    {
        $query = Menu::query()
            ->with([
                'food.nutrition',
                'food.category',
                'food.activeRecipe.ingredients.ingredient',
                'food.tasteTags',
                'vendor',
                'food.allergens',
            ]);

        return $this->allergenConflictService->applySafetyFilters($query, $user);
    }

    public function getHealthRecommendations(User $user): Collection
    {
        return $this->getBaseRecommendationQuery($user)->get();
    }

    public function getBMIRecommendations(User $user): Collection
    {
        return $this->getBaseRecommendationQuery($user)->get();
    }

    public function getDiseaseRecommendations(User $user): Collection
    {
        return $this->getBaseRecommendationQuery($user)->get();
    }
}
