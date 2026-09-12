<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\AddToCartRequest;
use App\Http\Requests\UpdateCartItemRequest;
use App\Models\VendorMenu;
use App\Services\CartService;
use App\Services\NutritionService;
use Illuminate\Http\Request;

class CartController extends Controller
{
    protected CartService $cartService;

    public function __construct(CartService $cartService)
    {
        $this->cartService = $cartService;
    }

    public function index(Request $request)
    {
        $items = $this->cartService->getCart($request->user());

        return response()->json([
            'success' => true,
            'data' => $items,
        ]);
    }

    public function store(AddToCartRequest $request)
    {
        $item = $this->cartService->addToCart(
            $request->user(),
            $request->input('vendor_menu_id'),
            $request->input('quantity'),
            $request->input('note'),
            $request->input('selected_options', [])
        );

        return response()->json([
            'success' => true,
            'message' => 'เพิ่มสินค้าลงในตะกร้าสำเร็จ',
            'data' => $item,
        ], 201);
    }

    public function update(UpdateCartItemRequest $request, int $id)
    {
        $item = $this->cartService->updateCartItem(
            $request->user(),
            $id,
            $request->input('quantity'),
            $request->input('note'),
            $request->input('selected_options', [])
        );

        return response()->json([
            'success' => true,
            'message' => 'อัปเดตรายการสินค้าในตะกร้าสำเร็จ',
            'data' => $item,
        ]);
    }

    public function destroy(Request $request, int $id)
    {
        $this->cartService->removeFromCart($request->user(), $id);

        return response()->json([
            'success' => true,
            'message' => 'ลบสินค้าออกจากตะกร้าสำเร็จ',
        ]);
    }

    public function clear(Request $request)
    {
        $this->cartService->clearCart($request->user());

        return response()->json([
            'success' => true,
            'message' => 'ล้างตะกร้าสำเร็จ',
        ]);
    }

    public function summary(Request $request)
    {
        $summary = $this->cartService->getSummary($request->user());

        return response()->json([
            'success' => true,
            'data' => $summary,
        ]);
    }

    public function nutritionPreview(Request $request, NutritionService $nutritionService)
    {
        $request->validate([
            'items' => 'required|array',
            'items.*.menu_id' => 'required|exists:vendor_menus,id',
            'items.*.quantity' => 'required|integer|min:1',
        ]);

        $items = $request->input('items', []);

        $cartCalories = 0;
        $cartProtein = 0;
        $cartCarbs = 0;
        $cartFat = 0;
        $cartSugar = 0;
        $cartSodium = 0;

        $itemContributions = [];

        foreach ($items as $item) {
            $menu = VendorMenu::with(['nutrition', 'food'])->find($item['menu_id']);
            if ($menu && $menu->nutrition) {
                $qty = $item['quantity'];

                $c = ($menu->nutrition->calories ?? 0) * $qty;
                $p = ($menu->nutrition->protein ?? 0) * $qty;
                $carb = ($menu->nutrition->carbs ?? 0) * $qty;
                $f = ($menu->nutrition->fat ?? 0) * $qty;
                $s = ($menu->nutrition->sugar ?? 0) * $qty;
                $so = ($menu->nutrition->sodium ?? 0) * $qty;

                $cartCalories += $c;
                $cartProtein += $p;
                $cartCarbs += $carb;
                $cartFat += $f;
                $cartSugar += $s;
                $cartSodium += $so;

                $itemContributions[] = [
                    'menu_id' => $menu->id,
                    'name' => $menu->food?->name ?? $menu->name ?? 'อาหาร',
                    'calories' => (int) round($c),
                    'protein' => round($p, 1),
                    'carbohydrate' => round($carb, 1),
                    'fat' => round($f, 1),
                    'sugar' => round($s, 1),
                    'sodium' => (int) round($so),
                ];
            }
        }

        $cartNutrients = [
            'calories' => $cartCalories,
            'protein' => round($cartProtein, 1),
            'carbohydrate' => round($cartCarbs, 1),
            'fat' => round($cartFat, 1),
            'sugar' => round($cartSugar, 1),
            'sodium' => (int) round($cartSodium),
        ];

        // Call NutritionService with additional cart nutrients
        $serviceData = $nutritionService->getNutritionData($request->user(), $cartNutrients);

        $today = $serviceData['today'];
        $goal = $serviceData['goal'];

        // Healthy alternative check
        $healthyAlternative = null;
        foreach ($items as $item) {
            $menu = VendorMenu::with(['nutrition', 'food'])->find($item['menu_id']);
            if ($menu && $menu->nutrition) {
                $origC = $menu->nutrition->calories ?? 0;
                $origSu = $menu->nutrition->sugar ?? 0;
                $origSo = $menu->nutrition->sodium ?? 0;

                // Thresholds: Cal > 450, Sugar > 15, Sodium > 800
                if ($origC > 450 || $origSu > 15 || $origSo > 800) {
                    $catId = $menu->food?->category_id;
                    if ($catId) {
                        // Find other menus in same category with lower calories
                        $altMenu = VendorMenu::where('id', '!=', $menu->id)
                            ->where('is_available', true)
                            ->whereHas('food', function ($q) use ($catId) {
                                $q->where('category_id', $catId);
                            })
                            ->whereHas('nutrition', function ($q) use ($origC) {
                                $q->where('calories', '<', $origC * 0.85);
                            })
                            ->with('nutrition')
                            ->get()
                            ->sortBy(function ($m) {
                                return $m->nutrition->calories ?? 9999;
                            })
                            ->first();

                        if ($altMenu && $altMenu->nutrition) {
                            $altC = $altMenu->nutrition->calories ?? 0;
                            $altSu = $altMenu->nutrition->sugar ?? 0;
                            $altSo = $altMenu->nutrition->sodium ?? 0;

                            $calDiff = $altC - $origC;
                            $sugarDiff = $altSu - $origSu;
                            $sodiumDiff = $altSo - $origSo;

                            // Simulate score after replacing 1 portion
                            $hypotheticalCart = $cartNutrients;
                            $hypotheticalCart['calories'] += $calDiff;
                            $hypotheticalCart['protein'] += ($altMenu->nutrition->protein ?? 0) - ($menu->nutrition->protein ?? 0);
                            $hypotheticalCart['carbohydrate'] += ($altMenu->nutrition->carbs ?? 0) - ($menu->nutrition->carbs ?? 0);
                            $hypotheticalCart['fat'] += ($altMenu->nutrition->fat ?? 0) - ($menu->nutrition->fat ?? 0);
                            $hypotheticalCart['sugar'] += $sugarDiff;
                            $hypotheticalCart['sodium'] += $sodiumDiff;

                            $hypotheticalServiceData = $nutritionService->getNutritionData($request->user(), $hypotheticalCart);
                            $scoreAfter = $hypotheticalServiceData['nutrition_score'];

                            $healthyAlternative = [
                                'original_menu_id' => $menu->id,
                                'original_name' => $menu->food?->name ?? $menu->name ?? 'อาหารเดิม',
                                'alternative_menu_id' => $altMenu->id,
                                'alternative_name' => $altMenu->food?->name ?? $altMenu->name ?? 'อาหารทางเลือก',
                                'calories_diff' => (int) round($calDiff),
                                'protein_diff' => (int) round(($altMenu->nutrition->protein ?? 0) - ($menu->nutrition->protein ?? 0)),
                                'sugar_diff' => round($sugarDiff, 1),
                                'sodium_diff' => (int) round($sodiumDiff),
                                'score_before' => $serviceData['nutrition_score'],
                                'score_after' => $scoreAfter,
                            ];
                            break;
                        }
                    }
                }
            }
        }

        return response()->json([
            'today' => [
                'calories' => $today['energy'],
                'protein' => $today['protein'],
                'carbohydrate' => $today['carbohydrate'],
                'fat' => $today['fat'],
                'sugar' => $today['sugar'],
                'sodium' => $today['sodium'],
            ],
            'cart' => $cartNutrients,
            'after_order' => [
                'calories' => $today['energy'] + $cartNutrients['calories'],
                'protein' => round($today['protein'] + $cartNutrients['protein'], 1),
                'carbohydrate' => round($today['carbohydrate'] + $cartNutrients['carbohydrate'], 1),
                'fat' => round($today['fat'] + $cartNutrients['fat'], 1),
                'sugar' => round($today['sugar'] + $cartNutrients['sugar'], 1),
                'sodium' => (int) round($today['sodium'] + $cartNutrients['sodium']),
            ],
            'goal' => [
                'calories' => $goal['energy'],
                'protein' => $goal['protein'],
                'carbohydrate' => $goal['carbohydrate'],
                'fat' => $goal['fat'],
                'sugar' => $goal['sugar'],
                'sodium' => $goal['sodium'],
            ],
            'score' => $serviceData['nutrition_score'],
            'recommendations' => $serviceData['recommendations'],
            'item_contributions' => $itemContributions,
            'healthy_alternative' => $healthyAlternative,
        ]);
    }
}
