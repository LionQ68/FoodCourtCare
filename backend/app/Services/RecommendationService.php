<?php

namespace App\Services;

use App\Models\User;
use App\Repositories\Contracts\RecommendationRepositoryInterface;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Pagination\Paginator;
use Illuminate\Support\Collection;

class RecommendationService extends BaseService
{
    private RecommendationRepositoryInterface $recommendationRepository;

    private HealthRankingService $healthRankingService;

    public function __construct(
        RecommendationRepositoryInterface $recommendationRepository,
        ?HealthRankingService $healthRankingService = null
    ) {
        $this->recommendationRepository = $recommendationRepository;
        $this->healthRankingService = $healthRankingService ?? app(HealthRankingService::class);
    }

    public function getGeneral(User $user)
    {
        // 1. Fetch safe candidate menus using the shared SQL safety pipeline
        $candidates = $this->recommendationRepository->getHealthRecommendations($user);

        // 2. Apply the existing safety filter, then rank compatible menus by nutrition suitability.
        $filteredItems = $this->healthRankingService->filterCompatible($user, $candidates);

        return $this->paginateCollection(collect($filteredItems));
    }

    public function getHealth(User $user)
    {
        $healthProfile = $user->healthProfile;
        if (! $healthProfile) {
            abort(404, 'Health profile not found.');
        }

        $candidates = $this->recommendationRepository->getHealthRecommendations($user);
        $filtered = $this->healthRankingService->filterCompatible($user, $candidates);

        return $this->paginateCollection(collect($filtered));
    }

    public function getBMI(User $user)
    {
        $healthProfile = $user->healthProfile;
        if (! $healthProfile) {
            abort(404, 'Health profile not found.');
        }

        $candidates = $this->recommendationRepository->getBMIRecommendations($user);
        $filtered = $this->healthRankingService->filterCompatible($user, $candidates);

        return $this->paginateCollection(collect($filtered));
    }

    public function getDisease(User $user)
    {
        $candidates = $this->recommendationRepository->getDiseaseRecommendations($user);
        $filtered = $this->healthRankingService->filterCompatible($user, $candidates);

        return $this->paginateCollection(collect($filtered));
    }

    public function getHomeGroups(User $user): array
    {
        $candidates = $this->recommendationRepository->getHealthRecommendations($user);
        $filteredItems = $this->healthRankingService->filterCompatible($user, $candidates);

        $meals = [];
        $drinksDessertsSnacks = [];
        $other = [];

        $mealSlugs = ['healthy-food', 'made-to-order', 'curry-on-rice', 'noodles', 'northern-food'];
        $secondarySlugs = ['drinks-desserts', 'drinks', 'beverages', 'desserts', 'snacks', 'ice-cream'];

        foreach ($filteredItems as $item) {
            $slug = strtolower(trim($item['menu']->food?->category?->slug ?? ''));

            if (in_array($slug, $secondarySlugs, true)) {
                if (count($drinksDessertsSnacks) < 6) {
                    $drinksDessertsSnacks[] = $item;
                }
            } elseif (in_array($slug, $mealSlugs, true)) {
                $meals[] = $item;
            } else {
                if (count($other) < 6) {
                    $other[] = $item;
                }
            }
        }

        return [
            'meals' => $meals,
            'drinks_desserts_snacks' => $drinksDessertsSnacks,
            'other' => $other,
            'meta' => [
                'meal_limit' => null,
                'secondary_limit' => 6,
                'other_limit' => 6,
            ],
        ];
    }

    public function getByHealth(User $user)
    {
        $candidates = $this->recommendationRepository->getHealthRecommendations($user);
        $filtered = $this->healthRankingService->filterCompatible($user, $candidates);

        return collect($filtered)->take(10)->map(fn ($item) => $item['menu']);
    }

    public function refreshFor(User $user): Collection
    {
        $candidates = $this->recommendationRepository->getHealthRecommendations($user);
        $filteredItems = $this->healthRankingService->filterCompatible($user, $candidates);

        return collect($filteredItems);
    }

    private function paginateCollection(Collection $items, $perPage = 15)
    {
        $page = Paginator::resolveCurrentPage() ?: 1;
        $offset = ($page * $perPage) - $perPage;

        return new LengthAwarePaginator(
            $items->slice($offset, $perPage)->values(),
            $items->count(),
            $perPage,
            $page,
            ['path' => Paginator::resolveCurrentPath()]
        );
    }
}
