<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ManualMeal;
use App\Models\Menu;
use App\Services\ManualMealMenuSearchService;
use App\Services\NutritionService;
use App\Support\ImagePathNormalizer;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class ManualMealController extends Controller
{
    public function __construct(private ManualMealMenuSearchService $menuSearch) {}

    private function snapshot(Menu $menu): ?array
    {
        $nutrition = $menu->food?->nutrition;
        if (! $nutrition) {
            return null;
        }
        $result = [];
        foreach (['energy' => 'calories', 'protein' => 'protein', 'carbohydrate' => 'carbs', 'fat' => 'fat', 'sugar' => 'sugar', 'sodium' => 'sodium'] as $key => $field) {
            if (! is_numeric($nutrition->$field) || $nutrition->$field < 0) {
                return null;
            }
            $result[$key] = (float) $nutrition->$field;
        }

        $calculation = app(NutritionService::class)->calculateMenuNutrition(
            (int) $menu->food_id,
            (int) $menu->vendor_id
        );
        if ($calculation !== null) {
            $result['nutrient_values'] = $calculation['nutrient_values'] ?? [];
            $result['calculation_status'] = $calculation['status'] ?? null;
        }

        return $result;
    }

    public function search(Request $request)
    {
        $data = $request->validate(['q' => ['nullable', 'string', 'max:150'], 'page' => ['sometimes', 'integer', 'min:1']]);
        [$menus, $hasMore] = $this->menuSearch->search((string) ($data['q'] ?? ''), (int) ($data['page'] ?? 1));
        $items = $menus->map(function ($menu) {
            $snapshot = $this->snapshot($menu);

            return $snapshot ? [
                'id' => $menu->id, 'name' => $menu->food->name,
                'vendor_name' => $menu->vendor?->name,
                'image_url' => ImagePathNormalizer::normalize($menu->image ?: $menu->food->default_image, url('/')),
                'nutrition_snapshot' => $snapshot,
                'match_score' => $menu->search_score,
            ] : null;
        })->filter()->values();

        return response()->json(['data' => $items, 'has_more' => $hasMore]);
    }

    public function index(Request $request)
    {
        $data = $request->validate(['date' => ['required', 'date_format:Y-m-d', 'before_or_equal:today']]);

        return response()->json(['data' => ManualMeal::where('user_id', $request->user()->id)
            ->where('eaten_on', $data['date'])->orderBy('id')->get()]);
    }

    private function validated(Request $request): array
    {
        return $request->validate([
            'eaten_on' => ['required', 'date_format:Y-m-d', 'before_or_equal:today'],
            'meal_type' => ['required', Rule::in(['Breakfast', 'Lunch', 'Dinner', 'Snack'])],
            'quantity' => ['required', 'numeric', 'min:0.01', 'max:100', 'decimal:0,2'],
            'note' => ['nullable', 'string', 'max:1000'],
        ]);
    }

    public function store(Request $request)
    {
        $data = $this->validated($request);
        $identity = $request->validate(['menu_id' => ['required', 'integer'], 'request_key' => ['required', 'uuid']]);
        $existing = ManualMeal::where('user_id', $request->user()->id)->where('request_key', $identity['request_key'])->first();
        if ($existing) {
            return response()->json(['data' => $existing]);
        }
        $menu = Menu::with(['food.nutrition', 'vendor'])->where('approval_status', 'approved')->findOrFail($identity['menu_id']);
        $snapshot = $this->snapshot($menu);
        abort_unless($snapshot, 422, 'เมนูนี้ยังไม่มีข้อมูลโภชนาการครบถ้วน');
        $meal = ManualMeal::firstOrCreate(
            ['user_id' => $request->user()->id, 'request_key' => $identity['request_key']],
            $data + ['menu_id' => $menu->id, 'name' => $menu->food->name,
                'vendor_name' => $menu->vendor?->name,
                'image_url' => ImagePathNormalizer::normalize($menu->image ?: $menu->food->default_image, url('/')),
                'nutrition_snapshot' => $snapshot]
        );

        return response()->json(['data' => $meal], 201);
    }

    public function update(Request $request, int $id)
    {
        $meal = ManualMeal::where('user_id', $request->user()->id)->findOrFail($id);
        $meal->update($this->validated($request));

        return response()->json(['data' => $meal]);
    }

    public function destroy(Request $request, int $id)
    {
        ManualMeal::where('user_id', $request->user()->id)->findOrFail($id)->delete();

        return response()->noContent();
    }
}
