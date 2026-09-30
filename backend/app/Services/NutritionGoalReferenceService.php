<?php

namespace App\Services;

use App\Models\NutrientDefinition;
use Illuminate\Support\Facades\Schema;

class NutritionGoalReferenceService
{
    /**
     * Build auditable targets for the configured 26-nutrient catalogue.
     * Null targets are intentional: the dashboard must never invent an RDA.
     *
     * @param  array<string, float|int>  $legacyGoal
     * @param  array<int, array<string, mixed>>  $diseaseRules
     * @return array<int, array<string, mixed>>
     */
    public function build(
        array $legacyGoal,
        int $age,
        string $sex,
        float $weightKg,
        float $tdee,
        array $diseaseRules = []
    ): array {
        $definitions = Schema::hasTable('nutrient_definitions')
            ? NutrientDefinition::query()
                ->where('is_active', true)
                ->orderBy('sort_order')
                ->orderBy('id')
                ->get(['code', 'name', 'name_th', 'unit'])
            : collect();

        // Migrations/tests that predate the flexible catalogue still receive
        // a deterministic 26-item contract from configuration.
        if ($definitions->isEmpty()) {
            $definitions = collect(config('thaifcd.nutrients', []))
                ->map(fn (array $item) => (object) $item);
        }

        $referenceSex = in_array($sex, ['male', 'female'], true) ? $sex : null;
        $adultReferences = config('nutrition_goals.adult_reference_values', []);
        $sources = config('nutrition_goals.sources', []);

        return $definitions->map(function ($definition) use (
            $legacyGoal,
            $age,
            $referenceSex,
            $weightKg,
            $tdee,
            $adultReferences,
            $sources,
            $diseaseRules
        ) {
            $code = (string) $definition->code;
            $target = null;
            $minimum = null;
            $maximum = null;
            $targetType = 'monitor_only';
            $sourceKeys = [];
            $notes = [];

            if ($code === 'energy') {
                $target = (float) ($legacyGoal['energy'] ?? round($tdee));
                $targetType = 'target';
                $sourceKeys = ['mifflin_1990', 'fao_pal_2004'];
            } elseif (in_array($code, ['protein', 'carbohydrate'], true)) {
                $target = isset($legacyGoal[$code]) ? (float) $legacyGoal[$code] : null;
                $targetType = 'target';
                $sourceKeys = ['thai_dri_2020'];
            } elseif ($code === 'fat') {
                $maximum = isset($legacyGoal['fat']) ? (float) $legacyGoal['fat'] : null;
                $targetType = 'upper_limit';
                $sourceKeys = ['who_healthy_diet'];
                $notes[] = 'ไขมันรวมแสดงเป็นเพดานตามสัดส่วนพลังงานที่ระบบคำนวณ';
            } elseif ($code === 'sugar') {
                $maximum = isset($legacyGoal['sugar']) ? (float) $legacyGoal['sugar'] : null;
                $targetType = 'proxy_upper_limit';
                $sourceKeys = ['who_healthy_diet'];
                $notes[] = 'ข้อมูลอาหารเป็นน้ำตาลรวม แต่เกณฑ์ WHO อ้างถึงน้ำตาลอิสระ จึงเป็นค่าประมาณเพื่อการติดตาม';
            } elseif ($code === 'sodium') {
                $maximum = isset($legacyGoal['sodium']) ? (float) $legacyGoal['sodium'] : 2000.0;
                $targetType = 'upper_limit';
                $sourceKeys = ['who_healthy_diet'];
            } elseif ($code === 'dietary_fiber') {
                if ($age >= 19 && $referenceSex !== null) {
                    $target = $referenceSex === 'male'
                        ? ($age <= 50 ? 38.0 : 30.0)
                        : ($age <= 50 ? 25.0 : 21.0);
                    $targetType = 'adequacy';
                    $sourceKeys = ['nih_dri'];
                }
            } elseif ($code === 'saturated_fat') {
                $maximum = round(($tdee * 0.10) / 9, 1);
                $targetType = 'upper_limit';
                $sourceKeys = ['who_fat_2023'];
            } elseif ($code === 'trans_fat') {
                $maximum = round(($tdee * 0.01) / 9, 1);
                $targetType = 'upper_limit';
                $sourceKeys = ['who_fat_2023'];
            } elseif ($code === 'cholesterol') {
                $notes[] = 'แสดงปริมาณที่ได้รับเท่านั้น ไม่มี RDA ทั่วไปในแค็ตตาล็อกที่เลือก';
            } elseif ($age >= 19 && $referenceSex !== null && isset($adultReferences[$code])) {
                $reference = $adultReferences[$code];
                $target = (float) $reference[$referenceSex];
                $targetType = 'adequacy';
                $sourceKeys = ['nih_dri'];

                // Adult age-band exceptions from the selected DRI catalogue.
                if ($code === 'calcium') {
                    if (($referenceSex === 'female' && $age >= 51)
                        || ($referenceSex === 'male' && $age >= 71)) {
                        $target = 1200.0;
                    }
                } elseif ($code === 'magnesium' && $age >= 31) {
                    $target = $referenceSex === 'male' ? 420.0 : 320.0;
                } elseif ($code === 'iron' && $referenceSex === 'female' && $age >= 51) {
                    $target = 8.0;
                } elseif ($code === 'vitamin_d' && $age >= 71) {
                    $target = 20.0;
                }
            }

            $appliedRules = collect($diseaseRules)
                ->filter(fn (array $rule) => ($rule['nutrient_code'] ?? null) === $code)
                ->values();

            foreach ($appliedRules as $rule) {
                if (array_key_exists('target', $rule)) {
                    $target = $rule['target'];
                }
                if (array_key_exists('minimum', $rule)) {
                    $minimum = $rule['minimum'];
                }
                if (array_key_exists('maximum', $rule)) {
                    $maximum = $maximum === null
                        ? $rule['maximum']
                        : min((float) $maximum, (float) $rule['maximum']);
                }
                $targetType = $rule['target_type'] ?? $targetType;
                if (! empty($rule['source'])) {
                    $sourceKeys[] = $rule['source'];
                }
                if (! empty($rule['note'])) {
                    $notes[] = $rule['note'];
                }
            }

            if (in_array($targetType, ['upper_limit', 'proxy_upper_limit', 'clinical_upper_limit'], true)
                && $maximum !== null) {
                $target = null;
                $minimum = null;
            } elseif ($targetType === 'minimum' && $minimum !== null) {
                $target = null;
                $maximum = null;
            }

            if ($referenceSex === null && $targetType === 'adequacy') {
                $target = null;
                $notes[] = 'ต้องระบุเพศสำหรับอ้างอิงโภชนาการ หรือกำหนดเป้าหมายโดยผู้เชี่ยวชาญ';
            }
            if ($age < 19 && $targetType === 'monitor_only') {
                $notes[] = 'ยังไม่ได้เปิดใช้ตารางอ้างอิงสำหรับผู้มีอายุต่ำกว่า 19 ปี';
            }

            $resolvedSources = collect(array_unique($sourceKeys))
                ->filter(fn (string $key) => isset($sources[$key]))
                ->map(fn (string $key) => ['code' => $key, ...$sources[$key]])
                ->values()
                ->all();

            return [
                'code' => $code,
                'name' => (string) $definition->name,
                'name_th' => (string) $definition->name_th,
                'unit' => (string) $definition->unit,
                'target_type' => $targetType,
                'minimum' => $minimum,
                'target' => $target,
                'maximum' => $maximum,
                'status' => ($target !== null || $minimum !== null || $maximum !== null)
                    ? 'available'
                    : 'monitor_only',
                'sources' => $resolvedSources,
                'applied_rules' => $appliedRules->all(),
                'notes' => array_values(array_unique($notes)),
                'calculation_context' => [
                    'age' => $age,
                    'sex_for_nutrition' => $referenceSex,
                    'weight_kg' => round($weightKg, 2),
                    'tdee_kcal' => round($tdee),
                ],
            ];
        })->values()->all();
    }
}
