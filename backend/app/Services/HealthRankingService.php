<?php

namespace App\Services;

use App\Models\User;
use App\Models\VendorMenu;
use Throwable;

/**
 * Disease/allergy compatibility filter followed by nutrition suitability ranking.
 *
 * The historical class name is retained to avoid changing the surrounding
 * service architecture.
 * Allergy exclusions are applied by AllergenConflictService before menus
 * reach this service; this service applies only disease compatibility rules.
 */
class HealthRankingService
{
    /** Disease slugs with implemented, testable automatic menu rules. */
    private const AUTOMATICALLY_SCREENED_DISEASES = [
        'diabetes',
        'hypertension',
        'heart-disease',
        'kidney',
        'cholesterol',
        'fatty-liver',
        'obesity',
        'gout',
        'gastritis',
        'food-allergy',
    ];

    private const MAX_SUGAR_PER_SERVING_G = 8.0;

    private const MAX_CARBS_PER_SERVING_G = 60.0;

    private const MAX_SODIUM_PER_SERVING_MG = 500.0;

    private const MAX_ENERGY_PER_SERVING_FOR_OBESITY_KCAL = 600.0;

    private const MAX_FAT_ENERGY_RATIO = 0.25;

    private const GOUT_HIGH_PURINE_KEYWORDS = [
        'เครื่องใน', 'ตับ', 'ไต', 'หัวใจ', 'ยอดผัก', 'ไก่', 'เป็ด', 'เนื้อวัว', 'เนื้อแดง',
        'ปลาซาร์ดีน', 'ปลาแอนโชวี', 'ปลาแมคเคอเรล', 'กุ้ง', 'หอย',
        'offal', 'organ meat', 'liver', 'kidney', 'chicken', 'duck', 'beef', 'red meat',
        'sardine', 'anchovy', 'mackerel', 'shrimp', 'shellfish',
    ];

    private AllergenConflictService $allergenConflictService;

    public function __construct(
        private ServingNutritionService $servingNutritionService,
        private RecommendationNutritionContextService $nutritionContextService,
        ?AllergenConflictService $allergenConflictService = null
    ) {
        $this->allergenConflictService = $allergenConflictService
            ?? app(AllergenConflictService::class);
    }

    /**
     * Return only menus compatible with the member's recorded diseases.
     * Compatible menus remain visible and are ranked by nutrition suitability.
     *
     * @param  iterable<VendorMenu>  $menus
     * @return array<int, array<string, mixed>>
     */
    public function filterCompatible(User $user, iterable $menus): array
    {
        $user->loadMissing(['diseases', 'allergens']);
        $context = $this->nutritionContextService->forUser($user);

        $items = [];
        foreach ($menus as $menu) {
            $result = $this->evaluateDiseaseCompatibility($user, $menu);
            if (! $result['compatible']) {
                continue;
            }

            $reasons = $this->buildFilterReasons($user, $result['matched_conditions']);

            $ranking = $this->rankNutrition($user, $menu, $context);
            $items[] = [
                'id' => $menu->id,
                'menu_id' => $menu->id,
                'vendor_menu_id' => $menu->id,
                'reason' => $reasons[0],
                'reasons' => $reasons,
                'warnings' => array_values(array_unique(array_merge(
                    $this->allergenConflictService->getWarningsForMenu($user, $menu),
                    $this->getDiseaseScreeningCautions($user)
                ))),
                'filter_basis' => ['diseases', 'allergies'],
                'matched_conditions' => $result['matched_conditions'],
                'score' => $ranking['score'],
                'recommendation_score' => $ranking['score'],
                'score_breakdown' => $ranking['breakdown'],
                'ranking_basis' => ['daily_goal', 'consumed_today', 'nutrition_per_serving', 'health_goal'],
                'algorithm_version' => '13A-NutritionSuitabilityRank',
                'menu' => $menu,
            ];
        }

        usort($items, fn (array $a, array $b) => ($b['score'] <=> $a['score']) ?: ($a['menu_id'] <=> $b['menu_id'])
        );

        return $items;
    }

    /**
     * Backward-compatible method name for callers outside RecommendationService.
     * The result is filtered and ranked by the same shared pipeline.
     */
    public function evaluateAndRank(User $user, iterable $menus): array
    {
        return $this->filterCompatible($user, $menus);
    }

    /** @return array{score: int, breakdown: array<string, int>} */
    private function rankNutrition(User $user, VendorMenu $menu, array $context): array
    {
        try {
            $nutrition = $this->servingNutritionService
                ->resolveServingNutrition($menu)['nutrition_per_serving'] ?? null;
        } catch (Throwable) {
            $nutrition = null;
        }
        $required = ['calories', 'protein', 'carbohydrate', 'fat', 'sugar', 'sodium'];
        if (! is_array($nutrition) || collect($required)->contains(
            fn (string $key) => ! array_key_exists($key, $nutrition) || ! is_numeric($nutrition[$key]) || (float) $nutrition[$key] < 0
        )) {
            return ['score' => 0, 'breakdown' => array_fill_keys(['energy', 'protein', 'carbohydrate', 'fat', 'sugar', 'sodium'], 0)];
        }

        $values = [
            'energy' => (float) $nutrition['calories'],
            'protein' => (float) $nutrition['protein'],
            'carbohydrate' => (float) $nutrition['carbohydrate'],
            'fat' => (float) $nutrition['fat'],
            'sugar' => (float) $nutrition['sugar'],
            'sodium' => (float) $nutrition['sodium'],
        ];
        $weights = $this->rankingWeights($user, $context['health_goal']['slug'] ?? 'general_health');
        $breakdown = [];
        foreach ($values as $key => $value) {
            $goal = max(1.0, (float) ($context['goal'][$key] ?? 0));
            $remaining = max(0.0, (float) ($context['remaining'][$key] ?? 0));
            if (in_array($key, ['sugar', 'sodium'], true)) {
                $ratio = $remaining > 0 ? $value / $remaining : ($value > 0 ? 2.0 : 0.0);
                $fit = max(0.0, 1.0 - max(0.0, $ratio - 0.35) / 0.65);
            } else {
                $mealTarget = min($remaining, $goal / 3);
                if ($mealTarget <= 0) {
                    $fit = $value <= 0 ? 1.0 : max(0.0, 1.0 - ($value / ($goal / 3)));
                } else {
                    $fit = max(0.0, 1.0 - abs($value - $mealTarget) / $mealTarget);
                }
            }
            $breakdown[$key] = (int) round($weights[$key] * $fit);
        }

        return ['score' => max(0, min(100, array_sum($breakdown))), 'breakdown' => $breakdown];
    }

    /** @return array<string, int> */
    private function rankingWeights(User $user, string $healthGoal): array
    {
        $weights = ['energy' => 25, 'protein' => 20, 'carbohydrate' => 10, 'fat' => 10, 'sugar' => 15, 'sodium' => 20];
        $diseases = $user->diseases->pluck('slug')->map(fn ($slug) => strtolower((string) $slug));
        if ($diseases->contains('diabetes') || $healthGoal === 'blood_sugar_control') {
            return ['energy' => 20, 'protein' => 15, 'carbohydrate' => 20, 'fat' => 5, 'sugar' => 25, 'sodium' => 15];
        }
        if ($diseases->intersect(['hypertension', 'heart-disease'])->isNotEmpty() || $healthGoal === 'sodium_control') {
            return ['energy' => 20, 'protein' => 15, 'carbohydrate' => 10, 'fat' => 10, 'sugar' => 10, 'sodium' => 35];
        }
        if ($diseases->contains('kidney')) {
            return ['energy' => 20, 'protein' => 20, 'carbohydrate' => 10, 'fat' => 10, 'sugar' => 10, 'sodium' => 30];
        }
        if ($healthGoal === 'muscle_gain') {
            return ['energy' => 25, 'protein' => 30, 'carbohydrate' => 15, 'fat' => 10, 'sugar' => 10, 'sodium' => 10];
        }
        if ($healthGoal === 'weight_management' || $diseases->contains('obesity')) {
            return ['energy' => 35, 'protein' => 20, 'carbohydrate' => 10, 'fat' => 10, 'sugar' => 15, 'sodium' => 10];
        }
        if ($diseases->intersect(['cholesterol', 'fatty-liver'])->isNotEmpty()) {
            return ['energy' => 25, 'protein' => 15, 'carbohydrate' => 10, 'fat' => 25, 'sugar' => 15, 'sodium' => 10];
        }

        return $weights;
    }

    /** @return string[] */
    public function getDiseaseConflictsForMenu(User $user, VendorMenu $menu): array
    {
        $user->loadMissing('diseases');
        $result = $this->evaluateDiseaseCompatibility($user, $menu);
        $namesBySlug = $user->diseases->keyBy(
            fn ($disease) => strtolower(trim((string) $disease->slug))
        );

        return array_values(array_map(
            fn (string $slug) => (string) ($namesBySlug->get($slug)?->name ?? $slug),
            $result['conflicting_conditions'] ?? []
        ));
    }

    /**
     * Conditions without a validated automatic rule remain selectable in the
     * health profile, but must never be silently presented as screened-safe.
     *
     * @return string[]
     */
    public function getDiseaseScreeningCautions(User $user): array
    {
        $user->loadMissing('diseases');

        $unassessed = $user->diseases
            ->filter(fn ($disease) => ! in_array(
                strtolower(trim((string) $disease->slug)),
                self::AUTOMATICALLY_SCREENED_DISEASES,
                true
            ))
            ->pluck('name')
            ->map(fn ($name) => trim((string) $name))
            ->filter()
            ->unique()
            ->values()
            ->all();

        if ($unassessed === []) {
            return [];
        }

        return [
            'ยังไม่มีเกณฑ์คัดกรองเมนูอัตโนมัติสำหรับ '.implode(', ', $unassessed).'; โปรดใช้คำแนะนำของแพทย์หรือนักกำหนดอาหาร',
        ];
    }

    /**
     * Return an explanation for every disease rule that rejected the menu.
     * The existing name-only conflict response is intentionally retained for
     * backward compatibility; this payload is for detail screens.
     *
     * @return array<int, array{disease: string, disease_slug: string, reasons: string[]}>
     */
    public function getDiseaseConflictDetailsForMenu(User $user, VendorMenu $menu): array
    {
        $user->loadMissing(['diseases', 'healthProfile']);
        $result = $this->evaluateDiseaseCompatibility($user, $menu);
        $conflictingSlugs = $result['conflicting_conditions'] ?? [];
        if ($conflictingSlugs === []) {
            return [];
        }

        $diseasesBySlug = $user->diseases->keyBy(
            fn ($disease) => strtolower(trim((string) $disease->slug))
        );

        try {
            $nutrition = $this->servingNutritionService
                ->resolveServingNutrition($menu)['nutrition_per_serving'] ?? null;
        } catch (Throwable) {
            $nutrition = null;
        }

        return array_values(array_map(function (string $slug) use (
            $user,
            $menu,
            $nutrition,
            $diseasesBySlug
        ): array {
            $disease = $diseasesBySlug->get($slug);
            $name = (string) ($disease?->name ?? $slug);
            if ($slug === 'kidney') {
                $stage = (string) ($disease?->pivot?->stage_code ?? 'unknown');
                if ($stage !== '' && $stage !== 'unknown') {
                    $name .= " (ระยะ {$stage})";
                }
            }

            return [
                'disease' => $name,
                'disease_slug' => $slug,
                'reasons' => $this->diseaseConflictReasons(
                    $slug,
                    $user,
                    $menu,
                    is_array($nutrition) ? $nutrition : null
                ),
            ];
        }, $conflictingSlugs));
    }

    /** @return string[] */
    private function diseaseConflictReasons(
        string $slug,
        User $user,
        VendorMenu $menu,
        ?array $nutrition
    ): array {
        $reasons = match ($slug) {
            'diabetes' => array_filter([
                $this->aboveLimitReason($nutrition, 'sugar', 'น้ำตาล', self::MAX_SUGAR_PER_SERVING_G, 'กรัม'),
                $this->aboveLimitReason($nutrition, 'carbohydrate', 'คาร์โบไฮเดรต', self::MAX_CARBS_PER_SERVING_G, 'กรัม'),
            ]),
            'hypertension', 'heart-disease' => array_filter([
                $this->aboveLimitReason($nutrition, 'sodium', 'โซเดียม', self::MAX_SODIUM_PER_SERVING_MG, 'มก.'),
            ]),
            'kidney' => array_filter([
                $this->aboveLimitReason($nutrition, 'sodium', 'โซเดียม', self::MAX_SODIUM_PER_SERVING_MG, 'มก.'),
                $this->aboveLimitReason(
                    $nutrition,
                    'protein',
                    'โปรตีน',
                    $this->kidneyProteinLimit($user),
                    'กรัม'
                ),
            ]),
            'cholesterol', 'fatty-liver' => $this->fatRatioConflictReasons($nutrition),
            'obesity' => array_filter([
                $this->aboveLimitReason(
                    $nutrition,
                    'calories',
                    'พลังงาน',
                    self::MAX_ENERGY_PER_SERVING_FOR_OBESITY_KCAL,
                    'กิโลแคลอรี'
                ),
                $this->aboveLimitReason($nutrition, 'sugar', 'น้ำตาล', self::MAX_SUGAR_PER_SERVING_G, 'กรัม'),
            ]),
            'gout' => $this->goutConflictReasons($menu),
            'gastritis' => $this->gastritisConflictReasons($menu),
            default => ['ระบบยังไม่มีเกณฑ์ที่ยืนยันความเหมาะสมสำหรับโรคนี้ จึงไม่แนะนำเมนูนี้'],
        };

        $reasons = array_values($reasons);

        return $reasons !== []
            ? $reasons
            : ['ข้อมูลโภชนาการหรือส่วนประกอบยังไม่ครบ จึงไม่สามารถยืนยันว่าเมนูนี้เหมาะสมได้'];
    }

    private function aboveLimitReason(
        ?array $nutrition,
        string $key,
        string $label,
        float $maximum,
        string $unit
    ): ?string {
        if (! is_array($nutrition)
            || ! array_key_exists($key, $nutrition)
            || ! is_numeric($nutrition[$key])
            || (float) $nutrition[$key] < 0) {
            return "ไม่มีข้อมูล{$label}ที่ใช้ตรวจสอบเกณฑ์";
        }

        $value = (float) $nutrition[$key];
        if ($value <= $maximum) {
            return null;
        }

        return sprintf(
            '%s %s %s/จาน สูงกว่าเกณฑ์ไม่เกิน %s %s/จาน',
            $label,
            $this->formatNutritionNumber($value),
            $unit,
            $this->formatNutritionNumber($maximum),
            $unit
        );
    }

    /** @return string[] */
    private function fatRatioConflictReasons(?array $nutrition): array
    {
        if (! is_array($nutrition)
            || ! isset($nutrition['calories'], $nutrition['fat'])
            || ! is_numeric($nutrition['calories'])
            || ! is_numeric($nutrition['fat'])
            || (float) $nutrition['calories'] <= 0
            || (float) $nutrition['fat'] < 0) {
            return ['ไม่มีข้อมูลพลังงานหรือไขมันที่ใช้ตรวจสอบสัดส่วนพลังงานจากไขมัน'];
        }

        $ratio = (((float) $nutrition['fat'] * 9) / (float) $nutrition['calories']) * 100;

        return $ratio > self::MAX_FAT_ENERGY_RATIO * 100
            ? [sprintf(
                'พลังงานจากไขมัน %s%% สูงกว่าเกณฑ์ไม่เกิน %s%% ต่อจาน',
                $this->formatNutritionNumber($ratio),
                $this->formatNutritionNumber(self::MAX_FAT_ENERGY_RATIO * 100)
            )]
            : [];
    }

    /** @return string[] */
    private function goutConflictReasons(VendorMenu $menu): array
    {
        $ingredients = $menu->food?->activeRecipe?->ingredients;
        if (! $ingredients || $ingredients->isEmpty()) {
            return ['ไม่มีข้อมูลส่วนประกอบที่ใช้ตรวจสอบวัตถุดิบพิวรีนสูง'];
        }

        $matches = [];
        foreach ($ingredients as $recipeIngredient) {
            $ingredient = $recipeIngredient->ingredient;
            $displayName = trim((string) ($ingredient?->name_th ?: $ingredient?->name));
            $searchName = mb_strtolower(trim(
                (string) ($ingredient?->name ?? '').' '.(string) ($ingredient?->name_th ?? '')
            ));
            if ($searchName === '') {
                continue;
            }

            foreach (self::GOUT_HIGH_PURINE_KEYWORDS as $keyword) {
                if (str_contains($searchName, mb_strtolower($keyword))) {
                    $matches[] = $displayName !== '' ? $displayName : $keyword;
                    break;
                }
            }
        }

        $matches = array_values(array_unique($matches));

        return $matches !== []
            ? ['พบวัตถุดิบในกลุ่มพิวรีนสูง: '.implode(', ', $matches)]
            : ['ข้อมูลส่วนประกอบบางรายการไม่เพียงพอสำหรับตรวจสอบพิวรีน'];
    }

    /** @return string[] */
    private function gastritisConflictReasons(VendorMenu $menu): array
    {
        $matches = $menu->food?->tasteTags
            ?->flatMap(fn ($tag) => [$tag->name, $tag->slug])
            ->map(fn ($value) => trim((string) $value))
            ->filter(fn (string $value) => str_contains(mb_strtolower($value), 'spicy')
                || str_contains(mb_strtolower($value), 'sour')
                || str_contains(mb_strtolower($value), 'เผ็ด')
                || str_contains(mb_strtolower($value), 'เปรี้ยว'))
            ->unique()
            ->values()
            ->all() ?? [];

        return $matches !== []
            ? ['พบรสชาติที่อาจกระตุ้นอาการ: '.implode(', ', $matches)]
            : ['ไม่มีข้อมูลรสชาติที่เพียงพอสำหรับยืนยันความเหมาะสม'];
    }

    private function formatNutritionNumber(float $value): string
    {
        return abs($value - round($value)) < 0.001
            ? number_format($value, 0, '.', ',')
            : number_format($value, 1, '.', ',');
    }

    /**
     * @return array{compatible: bool, matched_conditions: array<int, string>, conflicting_conditions: array<int, string>}
     */
    private function evaluateDiseaseCompatibility(User $user, VendorMenu $menu): array
    {
        $diseaseSlugs = $user->diseases
            ->pluck('slug')
            ->map(fn ($slug) => strtolower(trim((string) $slug)))
            ->filter()
            ->unique()
            ->values()
            ->all();

        if ($diseaseSlugs === []) {
            return [
                'compatible' => true,
                'matched_conditions' => [],
                'conflicting_conditions' => [],
            ];
        }

        $matchedConditions = [];
        $nutritionSlugs = array_intersect($diseaseSlugs, [
            'diabetes', 'hypertension', 'heart-disease', 'kidney',
            'cholesterol', 'fatty-liver', 'obesity',
        ]);

        $nutrition = null;
        if ($nutritionSlugs !== []) {
            try {
                $nutrition = $this->servingNutritionService
                    ->resolveServingNutrition($menu)['nutrition_per_serving'] ?? null;
            } catch (Throwable) {
                return [
                    'compatible' => false,
                    'matched_conditions' => [],
                    'conflicting_conditions' => array_values($nutritionSlugs),
                ];
            }

            if (! is_array($nutrition)) {
                return [
                    'compatible' => false,
                    'matched_conditions' => [],
                    'conflicting_conditions' => array_values($nutritionSlugs),
                ];
            }
        }

        $conflictingConditions = [];
        foreach ($diseaseSlugs as $slug) {
            $compatible = match ($slug) {
                'diabetes' => $this->atMost($nutrition, 'sugar', self::MAX_SUGAR_PER_SERVING_G)
                    && $this->atMost($nutrition, 'carbohydrate', self::MAX_CARBS_PER_SERVING_G),
                'hypertension', 'heart-disease' => $this->atMost(
                    $nutrition,
                    'sodium',
                    self::MAX_SODIUM_PER_SERVING_MG
                ),
                'kidney' => $this->atMost($nutrition, 'sodium', self::MAX_SODIUM_PER_SERVING_MG)
                    && $this->atMost($nutrition, 'protein', $this->kidneyProteinLimit($user)),
                'cholesterol', 'fatty-liver' => $this->hasAcceptableFatRatio($nutrition),
                'obesity' => $this->atMost(
                    $nutrition,
                    'calories',
                    self::MAX_ENERGY_PER_SERVING_FOR_OBESITY_KCAL
                ) && $this->atMost($nutrition, 'sugar', self::MAX_SUGAR_PER_SERVING_G),
                'gout' => $this->hasNoGoutHighPurineIngredient($menu),
                'gastritis' => $this->hasNoGastritisTasteConflict($menu),
                // Food-allergy disease is enforced from the member's explicit
                // allergen records by AllergenConflictService.
                'food-allergy' => true,
                // Unsupported conditions remain visible with an explicit
                // caution from getDiseaseScreeningCautions(). Rejecting every
                // menu here would incorrectly claim a medical conflict.
                default => true,
            };

            if (! $compatible) {
                $conflictingConditions[] = $slug;

                continue;
            }

            if (in_array($slug, self::AUTOMATICALLY_SCREENED_DISEASES, true)) {
                $matchedConditions[] = $slug;
            }
        }

        return [
            'compatible' => $conflictingConditions === [],
            'matched_conditions' => $matchedConditions,
            'conflicting_conditions' => $conflictingConditions,
        ];
    }

    private function atMost(?array $nutrition, string $key, float $maximum): bool
    {
        return is_array($nutrition)
            && array_key_exists($key, $nutrition)
            && is_numeric($nutrition[$key])
            && (float) $nutrition[$key] >= 0
            && (float) $nutrition[$key] <= $maximum;
    }

    private function kidneyProteinLimit(User $user): float
    {
        $weightKg = (float) ($user->healthProfile?->weight ?? 65.0);

        return max(35.0, $weightKg * 0.8) / 3;
    }

    private function hasAcceptableFatRatio(?array $nutrition): bool
    {
        if (! is_array($nutrition)
            || ! isset($nutrition['calories'], $nutrition['fat'])
            || ! is_numeric($nutrition['calories'])
            || ! is_numeric($nutrition['fat'])
            || (float) $nutrition['calories'] <= 0
            || (float) $nutrition['fat'] < 0) {
            return false;
        }

        return (((float) $nutrition['fat'] * 9) / (float) $nutrition['calories'])
            <= self::MAX_FAT_ENERGY_RATIO;
    }

    private function hasNoGoutHighPurineIngredient(VendorMenu $menu): bool
    {
        $ingredients = $menu->food?->activeRecipe?->ingredients;
        if (! $ingredients || $ingredients->isEmpty()) {
            return false;
        }

        foreach ($ingredients as $recipeIngredient) {
            $ingredient = $recipeIngredient->ingredient;
            if (! $ingredient) {
                return false;
            }

            $name = mb_strtolower(trim(($ingredient->name ?? '').' '.($ingredient->name_th ?? '')));
            if ($name === '') {
                return false;
            }

            foreach (self::GOUT_HIGH_PURINE_KEYWORDS as $keyword) {
                if (str_contains($name, mb_strtolower($keyword))) {
                    return false;
                }
            }
        }

        return true;
    }

    private function hasNoGastritisTasteConflict(VendorMenu $menu): bool
    {
        $tasteSlugs = $menu->food?->tasteTags
            ?->flatMap(fn ($tag) => [$tag->slug, $tag->name])
            ->map(fn ($value) => mb_strtolower(trim((string) $value)))
            ->filter()
            ->all() ?? [];

        foreach ($tasteSlugs as $taste) {
            if (str_contains($taste, 'spicy')
                || str_contains($taste, 'sour')
                || str_contains($taste, 'เผ็ด')
                || str_contains($taste, 'เปรี้ยว')) {
                return false;
            }
        }

        return true;
    }

    /**
     * @param  array<int, string>  $matchedConditions
     * @return array<int, string>
     */
    private function buildFilterReasons(User $user, array $matchedConditions): array
    {
        $reasons = [];

        if ($matchedConditions !== []) {
            $namesBySlug = $user->diseases->keyBy(
                fn ($disease) => strtolower(trim((string) $disease->slug))
            );
            $labels = array_map(
                fn ($slug) => (string) ($namesBySlug->get($slug)?->name ?? $slug),
                $matchedConditions
            );
            $reasons[] = 'ผ่านการกรองตามโรคประจำตัว: '.implode(', ', $labels);
        }

        if ($user->allergens->isNotEmpty()) {
            $reasons[] = 'ไม่พบความขัดแย้งกับรายการแพ้อาหารที่คุณระบุ';
        }

        $hasUnsupportedDisease = $user->diseases->contains(fn ($disease) => ! in_array(
            strtolower(trim((string) $disease->slug)),
            self::AUTOMATICALLY_SCREENED_DISEASES,
            true
        ));
        if ($matchedConditions === [] && $hasUnsupportedDisease) {
            $reasons[] = 'มีโรคประจำตัวที่ยังไม่มีเกณฑ์คัดกรองเมนูอัตโนมัติ';
        }

        if ($reasons === []) {
            $reasons[] = 'ไม่พบข้อจำกัดจากโรคประจำตัวหรือการแพ้อาหารที่ระบุ';
        }

        return $reasons;
    }
}
