<?php

namespace App\Services;

use App\Models\ManualMeal;
use App\Models\Order;
use App\Models\User;
use Illuminate\Support\Carbon;

class RecommendationNutritionContextService
{
    public function __construct(private GoalCalculationService $goalCalculationService) {}

    /** @return array{goal: array<string, float|int>, today: array<string, float>, remaining: array<string, float>, health_goal: array<string, string>} */
    public function forUser(User $user): array
    {
        $calculation = $this->goalCalculationService->calculateUserGoal($user);
        $today = array_fill_keys(['energy', 'protein', 'carbohydrate', 'fat', 'sugar', 'sodium'], 0.0);

        $orders = Order::query()
            ->where('user_id', $user->id)
            ->where('status', 'completed')
            ->whereDate('completed_at', Carbon::today())
            ->with('items.menu.nutrition')
            ->get();

        foreach ($orders as $order) {
            foreach ($order->items as $item) {
                $nutrition = is_array($item->nutrition_snapshot)
                    ? $item->nutrition_snapshot
                    : ($item->menu?->nutrition ? [
                        'calories' => $item->menu->nutrition->calories,
                        'protein' => $item->menu->nutrition->protein,
                        'carbs' => $item->menu->nutrition->carbs,
                        'fat' => $item->menu->nutrition->fat,
                        'sugar' => $item->menu->nutrition->sugar,
                        'sodium' => $item->menu->nutrition->sodium,
                    ] : []);
                $this->add($today, $nutrition, (float) $item->quantity);
            }
        }

        foreach (ManualMeal::query()->where('user_id', $user->id)
            ->where('eaten_on', Carbon::today()->toDateString())->get() as $meal) {
            $this->add($today, $meal->totals());
        }

        $goal = $calculation['goal'];
        $remaining = [];
        foreach ($today as $key => $value) {
            $remaining[$key] = max(0.0, (float) ($goal[$key] ?? 0) - $value);
        }

        return [
            'goal' => $goal,
            'today' => $today,
            'remaining' => $remaining,
            'health_goal' => $calculation['health_goal'],
        ];
    }

    private function add(array &$totals, array $nutrition, float $quantity = 1.0): void
    {
        $map = [
            'energy' => ['energy', 'calories'],
            'protein' => ['protein'],
            'carbohydrate' => ['carbohydrate', 'carbs'],
            'fat' => ['fat'],
            'sugar' => ['sugar'],
            'sodium' => ['sodium'],
        ];
        foreach ($map as $target => $sources) {
            foreach ($sources as $source) {
                if (isset($nutrition[$source]) && is_numeric($nutrition[$source])) {
                    $totals[$target] += (float) $nutrition[$source] * $quantity;
                    break;
                }
            }
        }
    }
}
