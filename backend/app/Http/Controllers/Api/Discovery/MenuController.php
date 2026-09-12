<?php

namespace App\Http\Controllers\Api\Discovery;

use App\Http\Controllers\Controller;
use App\Http\Resources\MenuResource;
use App\Repositories\Contracts\MenuRepositoryInterface;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class MenuController extends Controller
{
    private MenuRepositoryInterface $menuRepository;

    public function __construct(MenuRepositoryInterface $menuRepository)
    {
        $this->menuRepository = $menuRepository;
    }

    public function index(): JsonResponse
    {
        return response()->json(MenuResource::collection($this->menuRepository->all()));
    }

    public function show(int $id): JsonResponse
    {
        $menu = $this->menuRepository->find($id);

        return $menu
            ? response()->json(new MenuResource($menu))
            : response()->json(['message' => 'Menu not found'], 404);
    }

    public function search(Request $request): JsonResponse
    {
        $query = $request->get('q', '');

        return response()->json(MenuResource::collection($this->menuRepository->search($query)));
    }

    public function byCategory(int $id): JsonResponse
    {
        return response()->json(MenuResource::collection($this->menuRepository->getByCategory($id)));
    }

    public function byTaste(int $id): JsonResponse
    {
        return response()->json(MenuResource::collection($this->menuRepository->getByTaste($id)));
    }

    public function byBudget(Request $request): JsonResponse
    {
        $maxPrice = $request->get('price', 0);

        return response()->json(MenuResource::collection($this->menuRepository->getByBudget($maxPrice)));
    }

    public function byCookTime(Request $request): JsonResponse
    {
        $maxTime = $request->get('time', 0);

        return response()->json(MenuResource::collection($this->menuRepository->getByCookTime($maxTime)));
    }

    public function nutrition(int $id): JsonResponse
    {
        $menu = $this->menuRepository->find($id);

        return $menu && $menu->nutrition
            ? response()->json($menu->nutrition)
            : response()->json(['message' => 'Nutrition data not found'], 404);
    }
}
