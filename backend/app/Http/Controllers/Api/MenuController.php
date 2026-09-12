<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\MenuRequest;
use App\Http\Resources\MenuResource;
use App\Http\Resources\NutritionResource;
use App\Models\Category;
use App\Models\Menu;
use App\Models\TasteTag;
use App\Services\AllergenConflictService;
use App\Services\HealthRankingService;
use App\Services\ManualMealMenuSearchService;
use App\Services\MenuService;
use App\Services\NutritionService;
use App\Services\ServingNutritionService;
use Illuminate\Http\Request;
use Illuminate\Pagination\LengthAwarePaginator;

class MenuController extends Controller
{
    public function __construct(
        private MenuService $menuService,
        private ManualMealMenuSearchService $menuSearch
    ) {
    }

    public function index(Request $request)
    {
        $query = Menu::query()->with([
            'vendor', 'food.category', 'food.nutrition',
            'food.activeRecipe.ingredients.ingredient.category', 'tasteTags', 'allergens',
        ]);
        if ($request->is('api/vendor/*')) {
            $query->where('vendor_id', $this->vendorId($request));
        } else {
            $query->where('is_available', true);

            if ($request->filled('vendor_id')) {
                $validated = $request->validate([
                    'vendor_id' => ['integer', 'exists:vendors,id'],
                ]);
                $query->where('vendor_id', $validated['vendor_id']);
            }
        }

        return MenuResource::collection($query->latest()->paginate());
    }

    public function show(Menu $menu)
    {
        abort_unless(($menu->approval_status ?? 'approved') === 'approved', 404);
        return new MenuResource($menu->load(['vendor', 'category', 'food.nutrition', 'food.activeRecipe.ingredients', 'tasteTags', 'allergens']));
    }

    public function search(Request $request)
    {
        $validated = $request->validate([
            'q' => ['required', 'string', 'max:150'],
            'page' => ['sometimes', 'integer', 'min:1'],
        ]);
        $page = (int) ($validated['page'] ?? 1);
        $perPage = 15;
        [$menus, $hasMore, $total] = $this->menuSearch->searchPublic(
            $validated['q'],
            $page,
            $perPage
        );
        $paginator = new LengthAwarePaginator(
            $menus,
            $total,
            $perPage,
            $page,
            [
                'path' => $request->url(),
                'query' => $request->query(),
            ]
        );

        return MenuResource::collection($paginator)->additional([
            'search' => [
                'mode' => 'fuzzy',
                'has_more' => $hasMore,
            ],
        ]);
    }

    public function byCategory(Category $category)
    {
        return MenuResource::collection($category->menus()->where('is_available', true)->with(['vendor', 'food.nutrition', 'food.activeRecipe.ingredients'])->paginate());
    }

    public function byTaste(TasteTag $tasteTag)
    {
        return MenuResource::collection($tasteTag->menus()->where('is_available', true)->with(['food.nutrition', 'food.activeRecipe.ingredients'])->paginate());
    }

    public function byBudget(Request $request)
    {
        return MenuResource::collection(Menu::query()->where('is_available', true)->with(['food.nutrition', 'food.activeRecipe.ingredients'])->whereBetween('price', [$request->query('min', 0), $request->query('max', 999999)])->paginate());
    }

    public function byCookTime(Request $request)
    {
        return MenuResource::collection(Menu::query()->where('is_available', true)->with(['food.nutrition', 'food.activeRecipe.ingredients'])->where('cook_time_minutes', '<=', $request->query('max', 15))->paginate());
    }

    public function nutrition(Menu $menu)
    {
        abort_unless(($menu->approval_status ?? 'approved') === 'approved', 404);
        return new NutritionResource($menu->nutrition);
    }

    public function nutritionImpact(
        Request $request,
        Menu $menu,
        NutritionService $nutritionService,
        ServingNutritionService $servingNutritionService,
        HealthRankingService $healthRankingService,
        AllergenConflictService $allergenConflictService
    ) {
        $validated = $request->validate([
            'quantity' => ['required', 'integer', 'min:1', 'max:99'],
        ]);
        $quantity = (int) $validated['quantity'];

        $menu->load([
            'vendor',
            'nutrition',
            'food.nutrition',
            'food.allergens',
            'food.activeRecipe.ingredients.ingredient',
            'food.tasteTags',
        ]);

        $servingData = $servingNutritionService->resolveServingNutrition($menu);
        $perServing = $servingData['nutrition_per_serving'];
        $allergyConflicts = $allergenConflictService->getDirectConflictsForMenu(
            $request->user(),
            $menu
        );
        $diseaseConflicts = $healthRankingService->getDiseaseConflictsForMenu(
            $request->user(),
            $menu
        );
        $cautions = $allergenConflictService->getWarningsForMenu($request->user(), $menu);

        $status = ($allergyConflicts !== [] || $diseaseConflicts !== [])
            ? 'conflict'
            : ($cautions !== [] ? 'caution' : 'safe');

        if (! is_array($perServing)) {
            return response()->json([
                'success' => true,
                'nutrition_available' => false,
                'quantity' => $quantity,
                'nutrition_data_warnings' => $servingData['nutrition_data_warnings'],
                'health_assessment' => [
                    'status' => $status,
                    'allergy_conflicts' => $allergyConflicts,
                    'disease_conflicts' => $diseaseConflicts,
                    'cautions' => $cautions,
                ],
            ]);
        }

        $menuNutrition = [];
        foreach ($perServing as $key => $value) {
            $menuNutrition[$key] = in_array($key, ['calories', 'sodium'], true)
                ? (int) round((float) $value * $quantity)
                : round((float) $value * $quantity, 1);
        }

        $data = $nutritionService->getNutritionData(
            $request->user(),
            $menuNutrition
        );
        $today = $data['today'];
        $goal = $data['goal'];
        $keyMap = [
            'calories' => 'energy',
            'protein' => 'protein',
            'carbohydrate' => 'carbohydrate',
            'fat' => 'fat',
            'sugar' => 'sugar',
            'sodium' => 'sodium',
        ];
        $afterMenu = [];
        $remainingAfter = [];
        $percentAfter = [];

        foreach ($keyMap as $publicKey => $serviceKey) {
            $after = (float) ($today[$serviceKey] ?? 0)
                + (float) ($menuNutrition[$publicKey] ?? 0);
            $target = (float) ($goal[$serviceKey] ?? 0);
            $afterMenu[$publicKey] = in_array($publicKey, ['calories', 'sodium'], true)
                ? (int) round($after)
                : round($after, 1);
            $remainingAfter[$publicKey] = in_array($publicKey, ['calories', 'sodium'], true)
                ? (int) round($target - $after)
                : round($target - $after, 1);
            $percentAfter[$publicKey] = $target > 0
                ? round(($after / $target) * 100, 1)
                : null;
        }

        return response()->json([
            'success' => true,
            'nutrition_available' => true,
            'quantity' => $quantity,
            'today' => [
                'calories' => $today['energy'],
                'protein' => $today['protein'],
                'carbohydrate' => $today['carbohydrate'],
                'fat' => $today['fat'],
                'sugar' => $today['sugar'],
                'sodium' => $today['sodium'],
            ],
            'menu_nutrition' => $menuNutrition,
            'after_menu' => $afterMenu,
            'goal' => [
                'calories' => $goal['energy'],
                'protein' => $goal['protein'],
                'carbohydrate' => $goal['carbohydrate'],
                'fat' => $goal['fat'],
                'sugar' => $goal['sugar'],
                'sodium' => $goal['sodium'],
            ],
            'remaining_after' => $remainingAfter,
            'percent_after' => $percentAfter,
            'profile_complete' => (bool) ($data['profile_context']['is_complete'] ?? false),
            'goal_mode' => $data['goal_mode'],
            'nutrition_data_warnings' => $servingData['nutrition_data_warnings'],
            'health_assessment' => [
                'status' => $status,
                'allergy_conflicts' => $allergyConflicts,
                'disease_conflicts' => $diseaseConflicts,
                'cautions' => $cautions,
            ],
        ]);
    }

    public function store(MenuRequest $request)
    {
        abort_if($request->user()?->role?->slug === 'admin', 403);
        return new MenuResource($this->menuService->create(
            array_merge($request->validated(), ['vendor_id' => $this->vendorId($request)])
        ));
    }

    public function update(MenuRequest $request, Menu $menu)
    {
        abort_if($request->user()?->role?->slug === 'admin', 403);
        abort_unless($menu->vendor_id === $this->vendorId($request), 404);

        return new MenuResource($this->menuService->update($menu, $request->validated()));
    }

    public function destroy(Request $request, Menu $menu)
    {
        abort_if($request->user()?->role?->slug === 'admin', 403);
        abort_unless($menu->vendor_id === $this->vendorId($request), 404);
        $menu->delete();

        return response()->noContent();
    }

    private function vendorId(Request $request): int
    {
        $vendor = $request->user()?->vendors()->first();
        abort_unless($vendor, 403, 'Vendor profile is required.');

        return $vendor->id;
    }
}
