<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\MenuRequest;
use App\Http\Resources\MenuResource;
use App\Http\Resources\NutritionResource;
use App\Models\Category;
use App\Models\Menu;
use App\Models\TasteTag;
use App\Services\MenuService;
use Illuminate\Http\Request;

class MenuController extends Controller
{
    public function __construct(private MenuService $menuService) {}

    public function index() { return MenuResource::collection(Menu::query()->with(['vendor', 'category', 'nutrition', 'tasteTags', 'allergens'])->where('is_available', true)->latest()->paginate()); }
    public function show(Menu $menu) { return new MenuResource($menu->load(['vendor', 'category', 'nutrition', 'tasteTags', 'allergens'])); }
    public function search(Request $request) { return MenuResource::collection(Menu::query()->where('name', 'like', '%' . $request->query('q') . '%')->paginate()); }
    public function byCategory(Category $category) { return MenuResource::collection($category->menus()->paginate()); }
    public function byTaste(TasteTag $tasteTag) { return MenuResource::collection($tasteTag->menus()->paginate()); }
    public function byBudget(Request $request) { return MenuResource::collection(Menu::query()->whereBetween('price', [$request->query('min', 0), $request->query('max', 999999)])->paginate()); }
    public function byCookTime(Request $request) { return MenuResource::collection(Menu::query()->where('cook_time_minutes', '<=', $request->query('max', 15))->paginate()); }
    public function nutrition(Menu $menu) { return new NutritionResource($menu->nutrition); }
    public function store(MenuRequest $request) { return new MenuResource($this->menuService->create($request->validated() + ['vendor_id' => $request->validated('vendor_id')])); }
    public function update(MenuRequest $request, Menu $menu) { return new MenuResource($this->menuService->update($menu, $request->validated())); }
    public function destroy(Menu $menu) { $menu->delete(); return response()->noContent(); }
}