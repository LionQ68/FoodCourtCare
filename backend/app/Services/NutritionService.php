<?php

namespace App\Services;

use App\Models\DailyWaterIntake;
use App\Models\Food;
use App\Models\ManualMeal;
use App\Models\Nutrition;
use App\Models\NutritionSource;
use App\Models\Order;
use App\Models\User;
use App\Support\ImagePathNormalizer;
use Illuminate\Support\Carbon;

class NutritionService
{
    public function __construct(
        private NutritionCalculator $nutritionCalculator,
        private GoalCalculationService $goalCalculationService
    ) {}

    public function getNutritionData(
        User $user,
        ?array $additionalNutrients = null,
        ?int $historyDays = null
    ) {
        $healthProfile = $user->healthProfile;
        $user->loadMissing(['diseases', 'allergens']);

        // 1. Resolve demographics
        $age = $healthProfile?->age ?? 25;
        $weight = (float) ($healthProfile?->weight ?? 65.0);
        $height = (float) ($healthProfile?->height ?? 170.0);
        $gender = $healthProfile?->gender ?? 'male';
        $activityLevel = $healthProfile?->activity_level ?? 'moderately_active';

        // Calculate BMI
        $bmi = 22.5;
        if ($height > 0) {
            $bmi = $weight / (($height / 100) ** 2);
        }

        // 2. Resolve personalized daily goal & disease adjustments
        $goalCalculation = $this->goalCalculationService->calculateUserGoal($user);
        $goal = $goalCalculation['goal'];
        $baseGoal = $goalCalculation['base_goal'];
        $goalMode = $goalCalculation['goal_mode'];
        $healthGoal = $goalCalculation['health_goal'];
        $appliedConditions = $goalCalculation['applied_conditions'];
        $warnings = $goalCalculation['warnings'];
        $goalDetails = $goalCalculation['goal_details'] ?? [];

        $goalEnergy = $goal['energy'];
        $goalProtein = $goal['protein'];
        $goalCarbs = $goal['carbohydrate'];
        $goalFat = $goal['fat'];
        $goalSugar = $goal['sugar'];
        $goalSodium = $goal['sodium'];

        // 5. Query Today's Consumed Nutrition
        $orders = Order::where('user_id', $user->id)
            ->where('status', 'completed')
            ->whereDate('completed_at', Carbon::today())
            ->with(['items.menu.nutrition', 'items.menu.food', 'items.menu.vendor'])
            ->get();

        $consumedEnergy = 0;
        $consumedProtein = 0;
        $consumedCarbs = 0;
        $consumedFat = 0;
        $consumedSugar = 0;
        $consumedSodium = 0;
        $nutrientTotals = [];
        $nutrientAvailableItems = [];
        $totalNutritionItems = 0;

        $meals = [];

        foreach ($orders as $order) {
            $hour = $order->completed_at ? $order->completed_at->hour : Carbon::now()->hour;
            if ($hour >= 5 && $hour < 11) {
                $mealType = 'Breakfast';
            } elseif ($hour >= 11 && $hour < 16) {
                $mealType = 'Lunch';
            } elseif ($hour >= 16 && $hour < 22) {
                $mealType = 'Dinner';
            } else {
                $mealType = 'Snack';
            }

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
                    ] : null);
                $qty = $item->quantity;

                if ($nutrition) {
                    $totalNutritionItems++;
                    $this->accumulateFlexibleNutrients(
                        $nutrition,
                        (float) $qty,
                        $nutrientTotals,
                        $nutrientAvailableItems
                    );
                    $itemEnergy = (int) (($nutrition['calories'] ?? 0) * $qty);
                    $itemProtein = (float) (($nutrition['protein'] ?? 0) * $qty);
                    $itemCarbs = (float) (($nutrition['carbs'] ?? 0) * $qty);
                    $itemFat = (float) (($nutrition['fat'] ?? 0) * $qty);
                    $itemSugar = (float) (($nutrition['sugar'] ?? 0) * $qty);
                    $itemSodium = (float) (($nutrition['sodium'] ?? 0) * $qty);

                    $consumedEnergy += $itemEnergy;
                    $consumedProtein += $itemProtein;
                    $consumedCarbs += $itemCarbs;
                    $consumedFat += $itemFat;
                    $consumedSugar += $itemSugar;
                    $consumedSodium += $itemSodium;

                    $imagePath = $item->menu?->image ?? $item->menu?->food?->default_image;
                    $imageUrl = ImagePathNormalizer::normalize($imagePath, url('/'));

                    $meals[] = [
                        'id' => $item->vendor_menu_id,
                        'type' => $mealType,
                        'name' => $item->menu?->food?->name ?? $item->menu?->name ?? 'อาหาร',
                        'vendor_name' => $item->menu?->vendor?->name,
                        'image_url' => $imageUrl,
                        'energy' => $itemEnergy,
                        'protein' => $itemProtein,
                        'carbohydrate' => $itemCarbs,
                        'fat' => $itemFat,
                    ];
                }
            }
        }

        foreach (ManualMeal::where('user_id', $user->id)->where('eaten_on', Carbon::today()->toDateString())->get() as $meal) {
            $totals = $meal->totals();
            $totalNutritionItems++;
            $this->accumulateFlexibleNutrients(
                $meal->nutrition_snapshot,
                (float) $meal->quantity,
                $nutrientTotals,
                $nutrientAvailableItems
            );
            $consumedEnergy += $totals['energy'];
            $consumedProtein += $totals['protein'];
            $consumedCarbs += $totals['carbohydrate'];
            $consumedFat += $totals['fat'];
            $consumedSugar += $totals['sugar'];
            $consumedSodium += $totals['sodium'];
            $meals[] = $totals + [
                'id' => 0, 'manual_meal_id' => $meal->id, 'source' => 'manual',
                'type' => $meal->meal_type, 'name' => $meal->name,
                'vendor_name' => $meal->vendor_name,
                'image_url' => $meal->image_url,
            ];
        }

        $today = [
            'energy' => $consumedEnergy,
            'protein' => round($consumedProtein, 1),
            'carbohydrate' => round($consumedCarbs, 1),
            'fat' => round($consumedFat, 1),
            'sugar' => round($consumedSugar, 1),
            'sodium' => (int) round($consumedSodium),
        ];

        $nutrients = collect($goalDetails)->map(function (array $detail) use (
            $nutrientTotals,
            $nutrientAvailableItems,
            $totalNutritionItems,
            $additionalNutrients
        ) {
            $code = $detail['code'];
            $additionalKey = match ($code) {
                'energy' => 'calories',
                'carbohydrate' => 'carbohydrate',
                default => $code,
            };
            $availableItems = $nutrientAvailableItems[$code] ?? 0;
            $consumed = $availableItems > 0 ? ($nutrientTotals[$code] ?? 0.0) : null;
            if ($additionalNutrients !== null && isset($additionalNutrients[$additionalKey])) {
                $consumed = ($consumed ?? 0) + (float) $additionalNutrients[$additionalKey];
                $availableItems++;
            }

            $dataStatus = match (true) {
                $totalNutritionItems === 0 && $additionalNutrients === null => 'no_intake',
                $availableItems === 0 => 'not_analysed',
                $availableItems < $totalNutritionItems => 'partial',
                default => 'available',
            };

            return [
                ...$detail,
                'consumed' => $consumed === null ? null : round($consumed, 2),
                'data_status' => $dataStatus,
            ];
        })->values()->all();

        // Mapped values for Preview evaluation
        $evalCalories = $today['energy'];
        $evalProtein = $today['protein'];
        $evalCarbs = $today['carbohydrate'];
        $evalFat = $today['fat'];
        $evalSugar = $today['sugar'];
        $evalSodium = $today['sodium'];

        if ($additionalNutrients) {
            $evalCalories += ($additionalNutrients['calories'] ?? 0);
            $evalProtein += ($additionalNutrients['protein'] ?? 0);
            $evalCarbs += ($additionalNutrients['carbohydrate'] ?? 0);
            $evalFat += ($additionalNutrients['fat'] ?? 0);
            $evalSugar += ($additionalNutrients['sugar'] ?? 0);
            $evalSodium += ($additionalNutrients['sodium'] ?? 0);
        }

        $evalNutrients = [
            'energy' => $evalCalories,
            'protein' => $evalProtein,
            'carbohydrate' => $evalCarbs,
            'fat' => $evalFat,
            'sugar' => $evalSugar,
            'sodium' => $evalSodium,
        ];

        $remaining = [
            'energy' => max(0, $goalEnergy - $evalCalories),
            'protein' => max(0, round($goalProtein - $evalProtein, 1)),
            'carbohydrate' => max(0, round($goalCarbs - $evalCarbs, 1)),
            'fat' => max(0, round($goalFat - $evalFat, 1)),
            'sugar' => max(0, round($goalSugar - $evalSugar, 1)),
            'sodium' => max(0, (int) round($goalSodium - $evalSodium)),
        ];

        $waterIntake = DailyWaterIntake::firstOrCreate(
            ['user_id' => $user->id, 'date' => Carbon::today()],
            ['current' => 0, 'goal' => 8]
        );

        $water = [
            'current' => $waterIntake->current,
            'goal' => $waterIntake->goal,
        ];

        $nutritionScore = $this->calculateScore($evalNutrients, $goal, $appliedConditions);
        $recommendations = $this->generateRecommendations($evalNutrients, $goal, $remaining, $appliedConditions);
        $history = $historyDays !== null
            ? $this->buildNutritionHistory($user, $goal, $historyDays)
            : null;
        $profileIsComplete = $healthProfile !== null
            && (int) $healthProfile->age > 0
            && (float) $healthProfile->weight > 0
            && (float) $healthProfile->height > 0
            && filled($healthProfile->gender)
            && filled($healthProfile->activity_level);
        $healthInsights = $history !== null
            ? $this->buildHealthInsights($history['summary'], $goal, $appliedConditions, $healthGoal)
            : [];
        $riskAssessment = $history !== null
            ? $this->buildRiskAssessment($profileIsComplete, $history['summary']['analyzable_days'])
            : null;

        return [
            'today' => $today,
            'goal' => $goal,
            'base_goal' => $baseGoal,
            'goal_mode' => $goalMode,
            'health_goal' => $healthGoal,
            'applied_conditions' => $appliedConditions,
            'warnings' => $warnings,
            'nutrients' => $nutrients,
            'energy_calculation' => $goalCalculation['energy_calculation'] ?? null,
            'reference_sources' => $goalCalculation['reference_sources'] ?? [],
            'remaining' => $remaining,
            'water' => $water,
            'nutrition_score' => $nutritionScore,
            'recommendations' => $recommendations,
            'meals' => $meals,
            'demographics' => [
                'age' => $age,
                'gender' => $gender,
                'height' => $height,
                'weight' => $weight,
                'bmi' => round($bmi, 1),
                'activity_level' => $activityLevel,
            ],
            'profile_context' => [
                'is_complete' => $profileIsComplete,
                'health_goal' => $healthGoal,
                'diseases' => $user->diseases
                    ->map(fn ($disease) => [
                        'id' => $disease->id,
                        'name' => $disease->name,
                        'slug' => $disease->slug,
                        'stage_system' => $disease->pivot?->stage_system,
                        'stage_code' => $disease->pivot?->stage_code,
                        'secondary_stage_code' => $disease->pivot?->secondary_stage_code,
                        'dialysis_status' => $disease->pivot?->dialysis_status,
                    ])
                    ->values()
                    ->all(),
                'allergies' => $user->allergens
                    ->map(fn ($allergen) => [
                        'id' => $allergen->id,
                        'name' => $allergen->name,
                        'slug' => $allergen->slug,
                    ])
                    ->values()
                    ->all(),
                'applied_conditions' => $appliedConditions,
                'goal_mode' => $goalMode,
            ],
            'history_period_days' => $historyDays,
            'nutrition_history' => $history['days'] ?? [],
            'history_summary' => $history['summary'] ?? null,
            'health_insights' => $healthInsights,
            'risk_assessment' => $riskAssessment,
        ];
    }

    /**
     * Add one immutable meal snapshot to the flexible 26-nutrient totals.
     * Missing nutrient values stay missing; they are never silently converted
     * to zero. Legacy six-value snapshots remain readable.
     */
    private function accumulateFlexibleNutrients(
        array $snapshot,
        float $quantity,
        array &$totals,
        array &$availableItems
    ): void {
        $values = [];
        foreach (($snapshot['nutrient_values'] ?? []) as $item) {
            $code = (string) ($item['code'] ?? '');
            if ($code !== '' && is_numeric($item['value'] ?? null)) {
                $values[$code] = (float) $item['value'];
            }
        }

        $legacy = [
            'energy' => $snapshot['calories'] ?? $snapshot['energy'] ?? null,
            'protein' => $snapshot['protein'] ?? null,
            'carbohydrate' => $snapshot['carbs'] ?? $snapshot['carbohydrate'] ?? null,
            'fat' => $snapshot['fat'] ?? null,
            'sugar' => $snapshot['sugar'] ?? null,
            'sodium' => $snapshot['sodium'] ?? null,
        ];
        foreach ($legacy as $code => $value) {
            if (! isset($values[$code]) && is_numeric($value)) {
                $values[$code] = (float) $value;
            }
        }

        foreach ($values as $code => $value) {
            $totals[$code] = ($totals[$code] ?? 0.0) + ($value * $quantity);
            $availableItems[$code] = ($availableItems[$code] ?? 0) + 1;
        }
    }

    /**
     * Build an auditable intake history from immutable order-item snapshots.
     * Missing snapshots are reported as incomplete and never replaced with a
     * menu's current nutrition, because doing so would rewrite history.
     */
    private function buildNutritionHistory(User $user, array $goal, int $historyDays): array
    {
        $historyDays = in_array($historyDays, [7, 14], true) ? $historyDays : 7;
        $end = Carbon::today()->endOfDay();
        $start = Carbon::today()->subDays($historyDays - 1)->startOfDay();
        $emptyValues = [
            'energy' => 0.0,
            'protein' => 0.0,
            'carbohydrate' => 0.0,
            'fat' => 0.0,
            'sugar' => 0.0,
            'sodium' => 0.0,
        ];

        $days = [];
        for ($date = $start->copy(); $date->lte($end); $date->addDay()) {
            $key = $date->toDateString();
            $days[$key] = [
                'date' => $key,
                'values' => $emptyValues,
                'items' => [],
                'complete_items' => 0,
                'total_items' => 0,
                'has_orders' => false,
                'is_analyzable' => false,
            ];
        }

        $orders = Order::query()
            ->where('user_id', $user->id)
            ->where('status', 'completed')
            ->whereBetween('completed_at', [$start, $end])
            ->with(['items.menu.food', 'items.menu.vendor'])
            ->get();

        foreach ($orders as $order) {
            if (! $order->completed_at) {
                continue;
            }

            $key = $order->completed_at->toDateString();
            if (! isset($days[$key])) {
                continue;
            }

            foreach ($order->items as $item) {
                $days[$key]['has_orders'] = true;
                $days[$key]['total_items']++;
                $snapshot = $this->normalizeNutritionSnapshot($item->nutrition_snapshot);
                $quantity = max(0, (int) $item->quantity);
                $itemNutrition = null;

                if ($snapshot !== null) {
                    $itemNutrition = [];
                    foreach ($emptyValues as $metric => $_) {
                        $value = $snapshot[$metric] * $quantity;
                        $itemNutrition[$metric] = in_array($metric, ['energy', 'sodium'], true)
                            ? (int) round($value)
                            : round($value, 1);
                    }
                }

                $imagePath = $item->menu?->image ?? $item->menu?->food?->default_image;
                $days[$key]['items'][] = [
                    'id' => $item->id,
                    'order_id' => $order->id,
                    'order_number' => $order->order_number,
                    'completed_at' => $order->completed_at->toIso8601String(),
                    'menu_id' => $item->vendor_menu_id,
                    'name' => $item->menu?->food?->name ?? 'เมนูที่สั่งซื้อ',
                    'vendor_name' => $item->menu?->vendor?->name,
                    'image_url' => ImagePathNormalizer::normalize($imagePath, url('/')),
                    'quantity' => $quantity,
                    'nutrition_complete' => $snapshot !== null,
                    'nutrition' => $itemNutrition,
                ];

                if ($snapshot === null) {
                    continue;
                }

                foreach ($emptyValues as $metric => $_) {
                    $days[$key]['values'][$metric] += $snapshot[$metric] * $quantity;
                }
                $days[$key]['complete_items']++;
            }
        }

        foreach (ManualMeal::where('user_id', $user->id)
            ->whereBetween('eaten_on', [$start->toDateString(), $end->toDateString()])->get() as $meal) {
            $key = $meal->eaten_on;
            $totals = $meal->totals();
            $days[$key]['has_orders'] = true; // Existing UI uses this flag for any recorded food.
            $days[$key]['total_items']++;
            $days[$key]['complete_items']++;
            foreach ($totals as $metric => $value) {
                $days[$key]['values'][$metric] += $value;
            }
            $days[$key]['items'][] = [
                'id' => $meal->id, 'source' => 'manual', 'order_id' => 0,
                'order_number' => 'อาหารจากที่อื่น · บันทึกเอง',
                'completed_at' => $meal->eaten_on.'T12:00:00',
                'menu_id' => $meal->menu_id, 'name' => $meal->name,
                'vendor_name' => $meal->vendor_name,
                'image_url' => $meal->image_url, 'quantity' => $meal->quantity,
                'nutrition_complete' => true, 'nutrition' => $totals,
            ];
        }

        $totalItems = 0;
        $completeItems = 0;
        $daysWithOrders = 0;
        $analyzableDays = 0;
        $average = $emptyValues;
        $daysAboveGoal = array_fill_keys(array_keys($emptyValues), 0);

        foreach ($days as &$day) {
            $day['is_analyzable'] = $day['total_items'] > 0
                && $day['complete_items'] === $day['total_items'];
            $day['values']['energy'] = (int) round($day['values']['energy']);
            $day['values']['protein'] = round($day['values']['protein'], 1);
            $day['values']['carbohydrate'] = round($day['values']['carbohydrate'], 1);
            $day['values']['fat'] = round($day['values']['fat'], 1);
            $day['values']['sugar'] = round($day['values']['sugar'], 1);
            $day['values']['sodium'] = (int) round($day['values']['sodium']);

            $totalItems += $day['total_items'];
            $completeItems += $day['complete_items'];
            $daysWithOrders += $day['has_orders'] ? 1 : 0;

            if (! $day['is_analyzable']) {
                continue;
            }

            $analyzableDays++;
            foreach ($emptyValues as $metric => $_) {
                $average[$metric] += $day['values'][$metric];
                if (($goal[$metric] ?? 0) > 0 && $day['values'][$metric] > $goal[$metric]) {
                    $daysAboveGoal[$metric]++;
                }
            }
        }
        unset($day);

        if ($analyzableDays > 0) {
            foreach ($average as $metric => $value) {
                $average[$metric] = in_array($metric, ['energy', 'sodium'], true)
                    ? (int) round($value / $analyzableDays)
                    : round($value / $analyzableDays, 1);
            }
        }

        return [
            'days' => array_values($days),
            'summary' => [
                'total_days' => $historyDays,
                'days_with_orders' => $daysWithOrders,
                'analyzable_days' => $analyzableDays,
                'coverage_percent' => (int) round(($analyzableDays / $historyDays) * 100),
                'complete_items' => $completeItems,
                'total_items' => $totalItems,
                'complete_item_percent' => $totalItems > 0
                    ? (int) round(($completeItems / $totalItems) * 100)
                    : 0,
                'average' => $average,
                'days_above_goal' => $daysAboveGoal,
            ],
        ];
    }

    private function normalizeNutritionSnapshot(mixed $snapshot): ?array
    {
        if (! is_array($snapshot)) {
            return null;
        }

        $keys = [
            'energy' => 'calories',
            'protein' => 'protein',
            'fat' => 'fat',
            'sugar' => 'sugar',
            'sodium' => 'sodium',
        ];
        $normalized = [];

        foreach ($keys as $metric => $key) {
            if (! array_key_exists($key, $snapshot) || ! is_numeric($snapshot[$key])) {
                return null;
            }
            $normalized[$metric] = max(0, (float) $snapshot[$key]);
        }

        $carbohydrate = $snapshot['carbs'] ?? $snapshot['carbohydrate'] ?? null;
        if (! is_numeric($carbohydrate)) {
            return null;
        }
        $normalized['carbohydrate'] = max(0, (float) $carbohydrate);

        return $normalized;
    }

    private function buildRiskAssessment(bool $profileIsComplete, int $analyzableDays): array
    {
        if (! $profileIsComplete) {
            return [
                'status' => 'profile_incomplete',
                'title' => 'ยังวิเคราะห์แนวโน้มสุขภาพไม่ได้',
                'message' => 'กรุณากรอกเพศ อายุ ส่วนสูง น้ำหนัก และระดับกิจกรรมให้ครบก่อนเปรียบเทียบกับเป้าหมายส่วนบุคคล',
                'minimum_analyzable_days' => 7,
            ];
        }

        if ($analyzableDays < 7) {
            return [
                'status' => 'insufficient_history',
                'title' => 'ข้อมูลประวัติยังไม่เพียงพอ',
                'message' => "มีวันที่วิเคราะห์ได้ {$analyzableDays} วัน ต้องมีอย่างน้อย 7 วัน ระบบจึงจะแสดงแนวโน้มที่สัมพันธ์กับโปรไฟล์สุขภาพ",
                'minimum_analyzable_days' => 7,
            ];
        }

        return [
            'status' => 'diet_pattern_ready',
            'title' => 'พร้อมแสดงแนวโน้มการรับประทานอาหาร',
            'message' => 'ผลนี้เป็นการเปรียบเทียบพฤติกรรมการรับประทานกับเป้าหมาย ไม่ใช่การวินิจฉัยหรือเปอร์เซ็นต์ความเสี่ยงโรค',
            'minimum_analyzable_days' => 7,
        ];
    }

    private function buildHealthInsights(
        array $summary,
        array $goal,
        array $appliedConditions,
        array $healthGoal
    ): array {
        if (($summary['analyzable_days'] ?? 0) < 7) {
            return [];
        }

        $average = $summary['average'];
        $daysAbove = $summary['days_above_goal'];
        $insights = [];
        $addedMetrics = [];

        $addMetric = function (string $metric, string $title, string $context) use (
            &$insights,
            &$addedMetrics,
            $average,
            $daysAbove,
            $goal,
            $summary
        ): void {
            if (isset($addedMetrics[$metric])) {
                return;
            }
            $addedMetrics[$metric] = true;
            $observed = (float) ($average[$metric] ?? 0);
            $target = (float) ($goal[$metric] ?? 0);
            $unit = in_array($metric, ['energy'], true)
                ? 'kcal'
                : ($metric === 'sodium' ? 'mg' : 'g');
            $isAbove = $target > 0 && $observed > $target;
            $insights[] = [
                'severity' => $isAbove ? 'attention' : 'info',
                'metric' => $metric,
                'title' => $title,
                'message' => $isAbove
                    ? "ค่าเฉลี่ย {$observed} {$unit}/วันที่มีข้อมูลครบ สูงกว่าเป้าหมาย {$target} {$unit}; เกินเป้าหมาย {$daysAbove[$metric]} จาก {$summary['analyzable_days']} วัน — {$context}"
                    : "ค่าเฉลี่ย {$observed} {$unit}/วันที่มีข้อมูลครบ ไม่เกินเป้าหมาย {$target} {$unit} — {$context}",
                'observed' => $observed,
                'target' => $target,
                'unit' => $unit,
                'days_above_goal' => (int) ($daysAbove[$metric] ?? 0),
            ];
        };

        foreach ($appliedConditions as $condition) {
            $slug = $condition['slug'] ?? '';
            match ($slug) {
                'diabetes' => $addMetric('sugar', 'แนวโน้มน้ำตาลกับโรคเบาหวาน', 'ใช้ประกอบการติดตามอาหาร แต่ไม่แทนผลตรวจน้ำตาลในเลือด'),
                'hypertension', 'heart-disease' => $addMetric('sodium', 'แนวโน้มโซเดียมกับสุขภาพหัวใจและความดัน', 'ติดตามอาหารรสเค็มและอาหารแปรรูปเพิ่มเติม'),
                'kidney' => $addMetric('sodium', 'แนวโน้มโซเดียมกับโรคไต', 'เป้าหมายเฉพาะบุคคลควรยืนยันกับแพทย์หรือนักกำหนดอาหาร'),
                'cholesterol', 'fatty-liver' => $addMetric('fat', 'แนวโน้มไขมันรวม', 'ข้อมูลนี้ยังแยกไขมันอิ่มตัวและไขมันทรานส์ไม่ได้'),
                'obesity' => $addMetric('energy', 'แนวโน้มพลังงานกับการควบคุมน้ำหนัก', 'ควรประเมินร่วมกับน้ำหนักและกิจกรรมในระยะยาว'),
                'gout' => $insights[] = $this->unsupportedHealthMetricInsight('โรคเก๊าท์', 'พิวรีน'),
                'gastritis' => $insights[] = $this->unsupportedHealthMetricInsight('โรคกระเพาะอาหาร', 'ความเป็นกรด ความเผ็ด และเวลาอาหาร'),
                default => null,
            };

            if ($slug === 'kidney') {
                $addMetric('protein', 'แนวโน้มโปรตีนกับโรคไต', 'เป้าหมายโปรตีนต้องปรับตามระยะโรคและคำแนะนำของผู้รักษา');
            }
        }

        if ($insights === []) {
            match ($healthGoal['slug'] ?? 'general_health') {
                'muscle_gain' => $addMetric('protein', 'แนวโน้มโปรตีนกับเป้าหมายสร้างกล้ามเนื้อ', 'ควรพิจารณาร่วมกับการฝึกและการกระจายโปรตีนแต่ละมื้อ'),
                'weight_management', 'weight_gain' => $addMetric('energy', 'แนวโน้มพลังงานกับเป้าหมายน้ำหนัก', 'ควรติดตามน้ำหนักและกิจกรรมร่วมกันในระยะยาว'),
                'blood_sugar_control' => $addMetric('sugar', 'แนวโน้มน้ำตาลกับเป้าหมายสุขภาพ', 'ไม่แทนผลตรวจน้ำตาลในเลือด'),
                'sodium_control' => $addMetric('sodium', 'แนวโน้มโซเดียมกับเป้าหมายสุขภาพ', 'ติดตามอาหารรสเค็มและอาหารแปรรูปเพิ่มเติม'),
                default => $addMetric('energy', 'แนวโน้มพลังงานเทียบเป้าหมายรายวัน', 'ใช้เพื่อทบทวนรูปแบบการรับประทาน ไม่ใช่การวินิจฉัยโรค'),
            };
        }

        return array_values($insights);
    }

    private function unsupportedHealthMetricInsight(string $condition, string $missingMetric): array
    {
        return [
            'severity' => 'caution',
            'metric' => 'unsupported',
            'title' => "ข้อมูลสำหรับ {$condition} ยังไม่ครบ",
            'message' => "nutrition snapshot ปัจจุบันไม่มีข้อมูล {$missingMetric} จึงยังไม่สรุปแนวโน้มเฉพาะโรคนี้",
            'observed' => null,
            'target' => null,
            'unit' => null,
            'days_above_goal' => 0,
        ];
    }

    private function calculateScore(array $nutrients, array $goal, array $appliedConditions = []): int
    {
        $consumedEnergy = $nutrients['energy'] ?? 0;
        $consumedProtein = $nutrients['protein'] ?? 0;
        $consumedCarbs = $nutrients['carbohydrate'] ?? 0;
        $consumedFat = $nutrients['fat'] ?? 0;
        $consumedSugar = $nutrients['sugar'] ?? 0;
        $consumedSodium = $nutrients['sodium'] ?? 0;

        $goalEnergy = $goal['energy'];
        $goalProtein = $goal['protein'];
        $goalCarbs = $goal['carbohydrate'];
        $goalFat = $goal['fat'];
        $goalSugar = $goal['sugar'];
        $goalSodium = $goal['sodium'];

        $score = 100;

        // Calories Check
        if ($consumedEnergy > $goalEnergy) {
            $percentExcess = (($consumedEnergy - $goalEnergy) / $goalEnergy) * 100;
            $score -= min(25, $percentExcess * 1.5);
        } elseif ($consumedEnergy < ($goalEnergy * 0.5)) {
            $score -= 10;
        }

        // Sugar Check
        if ($consumedSugar > $goalSugar) {
            $percentExcess = (($consumedSugar - $goalSugar) / $goalSugar) * 100;
            $score -= min(25, $percentExcess * 2.0);
        }

        // Sodium Check
        if ($consumedSodium > $goalSodium) {
            $percentExcess = (($consumedSodium - $goalSodium) / $goalSodium) * 100;
            $score -= min(25, $percentExcess * 1.5);
        }

        // Fat Check
        if ($consumedFat > $goalFat) {
            $percentExcess = (($consumedFat - $goalFat) / $goalFat) * 100;
            $score -= min(15, $percentExcess * 1.0);
        }

        // Protein Check (want to meet goal)
        if ($consumedProtein < ($goalProtein * 0.5)) {
            $score -= 15;
        } elseif ($consumedProtein < ($goalProtein * 0.8)) {
            $score -= 5;
        }

        // Additional penalty if condition limits are exceeded
        foreach ($appliedConditions as $condition) {
            if ($condition['slug'] === 'diabetes' && $consumedSugar > $goalSugar) {
                $score -= 10; // Extra penalty for exceeding sugar limit with diabetes
            }
            if (($condition['slug'] === 'hypertension' || $condition['slug'] === 'heart-disease' || $condition['slug'] === 'kidney') && $consumedSodium > $goalSodium) {
                $score -= 10; // Extra penalty for exceeding sodium limit with hypertension/kidney
            }
        }

        return max(0, (int) round($score));
    }

    private function generateRecommendations(array $nutrients, array $goal, array $remaining, array $appliedConditions = []): array
    {
        $consumedEnergy = $nutrients['energy'] ?? 0;
        $consumedProtein = $nutrients['protein'] ?? 0;
        $consumedCarbs = $nutrients['carbohydrate'] ?? 0;
        $consumedFat = $nutrients['fat'] ?? 0;
        $consumedSugar = $nutrients['sugar'] ?? 0;
        $consumedSodium = $nutrients['sodium'] ?? 0;

        $goalEnergy = $goal['energy'];
        $goalProtein = $goal['protein'];
        $goalCarbs = $goal['carbohydrate'];
        $goalFat = $goal['fat'];
        $goalSugar = $goal['sugar'];
        $goalSodium = $goal['sodium'];

        $recommendations = [];

        // Disease Specific Recommendations
        foreach ($appliedConditions as $condition) {
            if ($condition['slug'] === 'diabetes') {
                if ($consumedSugar > ($goalSugar * 0.8)) {
                    $recommendations[] = 'เนื่องจากคุณมีโรคเบาหวาน ควรเลือกอาหารดัชนีน้ำตาลต่ำและเลี่ยงเครื่องดื่มเติมน้ำตาล';
                }
            }
            if ($condition['slug'] === 'hypertension' || $condition['slug'] === 'heart-disease') {
                if ($consumedSodium > ($goalSodium * 0.8)) {
                    $recommendations[] = 'เนื่องจากคุณมีสภาวะความดัน/โรคหัวใจ ควรหลีกเลี่ยงน้ำซุป เครื่องปรุงรสจัด และอาหารแปรรูป';
                }
            }
            if ($condition['slug'] === 'kidney') {
                if ($consumedProtein > ($goalProtein * 0.8)) {
                    $recommendations[] = 'เนื่องจากคุณมีโรคไต ควรจำกัดโปรตีนในมื้อถัดไปเพื่อลดภาระการทำงานของไต';
                }
            }
            if ($condition['slug'] === 'cholesterol' || $condition['slug'] === 'fatty-liver') {
                if ($consumedFat > ($goalFat * 0.8)) {
                    $recommendations[] = 'เนื่องจากคุณมีสภาวะไขมันสูง ควรหลีกเลี่ยงอาหารทอดและไขมันอิ่มตัว';
                }
            }
        }

        if ($remaining['protein'] > 15 && ! in_array('kidney', array_column($appliedConditions, 'slug'))) {
            $recommendations[] = 'วันนี้คุณยังต้องการโปรตีนเพิ่มอีก '.round($remaining['protein']).' กรัม (แนะนำ อกไก่ย่าง หรือเต้าหู้)';
        }
        if ($consumedSodium > $goalSodium) {
            $recommendations[] = 'คุณได้รับโซเดียมเกินปริมาณที่แนะนำแล้ว ควรหลีกเลี่ยงอาหารรสจัดในมื้อถัดไป';
        } else {
            $recommendations[] = 'พยายามจำกัดปริมาณโซเดียมในมื้อเย็นเพื่อสุขภาพหัวใจและความดันที่ดี';
        }
        if ($remaining['energy'] < 300) {
            $recommendations[] = 'พลังงานที่เหลือสำหรับวันนี้ค่อนข้างน้อย ('.$remaining['energy'].' kcal) ควรเน้นทานสลัดหรืออาหารแคลอรีต่ำ';
        }
        if ($consumedSugar > $goalSugar) {
            $recommendations[] = 'ปริมาณน้ำตาลของคุณในวันนี้สูงเกินเกณฑ์ ควรหลีกเลี่ยงเครื่องดื่มเติมน้ำตาลในมื้อถัดไป';
        }

        // Fallback recommendations if list is short
        if (count($recommendations) < 2) {
            $recommendations[] = 'ทานอาหารให้ตรงเวลาและเน้นผักผลไม้สด';
            $recommendations[] = 'เลือกอาหารให้หลากหลายและกระจายปริมาณสารอาหารให้เหมาะสมในแต่ละมื้อ';
        }

        return array_values(array_unique($recommendations));
    }

    /** Calculate a saved menu recipe without creating a new snapshot. */
    public function calculateMenuNutrition(int $foodId, ?int $vendorId = null): ?array
    {
        $food = Food::query()->with('activeRecipe.ingredients')->find($foodId);
        if (! $food?->activeRecipe) {
            return null;
        }

        $rows = $food->activeRecipe->ingredients->map(fn ($item) => [
            'ingredient_id' => $item->ingredient_id,
            'quantity' => (float) $item->quantity,
            'unit' => $item->unit,
            'loss_percent' => (float) $item->loss_percent,
        ])->all();

        $yieldServings = $food->activeRecipe->recipe_type === 'batch'
            ? (int) $food->activeRecipe->yield_servings
            : 1;
        $cookedBatchWeightG = $food->activeRecipe->recipe_type === 'batch'
            && $food->activeRecipe->cooked_batch_weight_g !== null
                ? (float) $food->activeRecipe->cooked_batch_weight_g
                : null;

        return [
            'recipe_type' => $food->activeRecipe->recipe_type,
            'yield_servings' => $yieldServings,
            'cooked_batch_weight_g' => $cookedBatchWeightG,
            ...$this->nutritionCalculator->calculate(
                $rows,
                $yieldServings,
                $vendorId,
                $cookedBatchWeightG
            ),
        ];
    }

    /** Recalculate through the same authoritative path used by preview and writes. */
    public function recalculateMenuNutrition(int $foodId, ?int $vendorId = null): ?array
    {
        $calculation = $this->calculateMenuNutrition($foodId, $vendorId);
        if ($calculation === null) {
            return null;
        }

        $this->writeRecipeSnapshot($foodId, $calculation);

        return $calculation;
    }

    /**
     * Create an immutable menu-nutrition version. Existing versions are retained
     * so historical references never change when a recipe is edited.
     */
    public function writeRecipeSnapshot(int $foodId, array $calculation): void
    {
        $totals = $calculation['nutrition'];
        $source = NutritionSource::query()->firstOrCreate(
            ['name' => 'Recipe Calculator'],
            [
                'publisher' => 'FoodCourtCare',
                'version' => 'Phase 12B',
                'is_active' => true,
            ]
        );

        $nutrition = Nutrition::query()->create([
            'calories' => $totals['calories'],
            'protein' => $totals['protein'],
            'carbs' => $totals['carbs'],
            'fat' => $totals['fat'],
            'sugar' => $totals['sugar'],
            'sodium' => $totals['sodium'],
        ]);

        $nextVersion = ((int) Food::query()->findOrFail($foodId)->versions()->max('version')) + 1;
        Food::query()->findOrFail($foodId)->versions()->update(['is_active' => false]);
        Food::query()->findOrFail($foodId)->versions()->create([
            'nutrition_id' => $nutrition->id,
            'nutrition_source_id' => $source->id,
            'version' => $nextVersion,
            'description' => 'Calculated from saved recipe',
            'effective_at' => now(),
            'is_active' => true,
        ]);
    }
}
