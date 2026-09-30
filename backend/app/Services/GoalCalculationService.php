<?php

namespace App\Services;

use App\Models\User;

class GoalCalculationService
{
    public function __construct(
        private NutritionGoalReferenceService $nutritionGoalReferenceService
    ) {}

    /**
     * Calculate personalized daily nutrition targets considering demographics,
     * the member's selected health goal, and chronic disease conditions.
     */
    public function calculateUserGoal(User $user): array
    {
        $healthProfile = $user->healthProfile;
        $user->loadMissing('diseases');

        // 1. Demographics
        $age = $healthProfile?->age ?? 25;
        $weight = (float) ($healthProfile?->weight ?? 65.0);
        $height = (float) ($healthProfile?->height ?? 170.0);
        $gender = strtolower($healthProfile?->gender ?? 'unspecified');
        $sexForNutrition = strtolower($healthProfile?->sex_for_nutrition
            ?? (in_array($gender, ['male', 'female'], true) ? $gender : 'unspecified'));
        $activityLevel = $healthProfile?->activity_level ?? 'moderately_active';

        // 2. Mifflin-St Jeor BMR Calculation
        if ($sexForNutrition === 'female') {
            $bmr = (10 * $weight) + (6.25 * $height) - (5 * $age) - 161;
        } elseif ($sexForNutrition === 'male') {
            $bmr = (10 * $weight) + (6.25 * $height) - (5 * $age) + 5;
        } else {
            $maleBmr = (10 * $weight) + (6.25 * $height) - (5 * $age) + 5;
            $femaleBmr = (10 * $weight) + (6.25 * $height) - (5 * $age) - 161;
            $bmr = ($maleBmr + $femaleBmr) / 2;
        }

        // 3. TDEE Multipliers
        $multipliers = [
            'sedentary' => 1.2,
            'lightly_active' => 1.375,
            'moderately_active' => 1.55,
            'very_active' => 1.725,
            'extra_active' => 1.9,
        ];
        $multiplier = $multipliers[$activityLevel] ?? 1.55;
        $tdee = $bmr * $multiplier;

        // Baseline targets
        $baseEnergy = (int) round($tdee);
        $baseProtein = (int) round(($tdee * 0.20) / 4);
        $baseCarbs = (int) round(($tdee * 0.50) / 4);
        $baseFat = (int) round(($tdee * 0.30) / 9);
        $baseSugar = (int) round(($tdee * 0.05) / 4);
        $baseSodium = 2000;

        // Active target initialized with baseline
        $goalEnergy = $baseEnergy;
        $goalProtein = $baseProtein;
        $goalCarbs = $baseCarbs;
        $goalFat = $baseFat;
        $goalSugar = min($baseSugar, 25);
        $goalSodium = $baseSodium;

        $appliedConditions = [];
        $warnings = [];
        $diseaseRules = [];

        if (! in_array($sexForNutrition, ['male', 'female'], true)) {
            $warnings[] = [
                'code' => 'sex_for_nutrition_unspecified',
                'message' => 'ยังไม่ได้ระบุเพศสำหรับการคำนวณโภชนาการ ระบบจึงใช้ค่ากลางของสมการหญิงและชายสำหรับ BMR และไม่กำหนดเป้าหมายจุลสารอาหารที่ขึ้นกับเพศ',
            ];
        }

        // Health goal is currently stored as JSON in health_profiles.notes.
        // Apply it before disease rules so medical constraints always win when
        // a lifestyle goal and a disease target overlap.
        $healthGoal = $this->resolveHealthGoal($healthProfile?->notes);

        switch ($healthGoal['slug']) {
            case 'weight_management':
                $goalEnergy = max(1200, $baseEnergy - 500);
                $goalProtein = (int) round(($goalEnergy * 0.25) / 4);
                $goalCarbs = (int) round(($goalEnergy * 0.45) / 4);
                $goalFat = (int) round(($goalEnergy * 0.30) / 9);
                $goalSugar = min($goalSugar, 20);
                break;

            case 'weight_gain':
                $goalEnergy = $baseEnergy + 300;
                $goalProtein = (int) round(($goalEnergy * 0.20) / 4);
                $goalCarbs = (int) round(($goalEnergy * 0.50) / 4);
                $goalFat = (int) round(($goalEnergy * 0.30) / 9);
                break;

            case 'blood_sugar_control':
                $goalSugar = min($goalSugar, 24);
                $goalCarbs = min($goalCarbs, (int) round(($goalEnergy * 0.45) / 4), 200);
                break;

            case 'sodium_control':
                $goalSodium = min($goalSodium, 1500);
                break;

            case 'muscle_gain':
                $goalEnergy = $baseEnergy + 300;
                $goalProtein = max($baseProtein, (int) round($weight * 1.6));
                $goalCarbs = (int) round(($goalEnergy * 0.50) / 4);
                $goalFat = (int) round(($goalEnergy * 0.25) / 9);
                break;
        }

        $diseases = $user->diseases ?? collect();

        foreach ($diseases as $disease) {
            $slug = strtolower($disease->slug);

            switch ($slug) {
                case 'diabetes':
                    $goalSugar = min($goalSugar, 24);
                    $carbCap = (int) round(($goalEnergy * 0.45) / 4);
                    $goalCarbs = min($goalCarbs, $carbCap, 200);
                    $appliedConditions[] = [
                        'slug' => 'diabetes',
                        'name' => 'โรคเบาหวาน',
                        'impact' => 'จำกัดน้ำตาลไม่เกิน 24 กรัม/วัน และคาร์โบไฮเดรตไม่เกิน 45% ของพลังงาน',
                    ];
                    $diseaseRules[] = [
                        'nutrient_code' => 'dietary_fiber',
                        'minimum' => round(14 * $goalEnergy / 1000, 1),
                        'target_type' => 'minimum',
                        'source' => 'ada_2026',
                        'note' => 'เป้าหมายใยอาหารอย่างน้อย 14 กรัมต่อพลังงาน 1,000 kcal สำหรับผู้เป็นเบาหวาน',
                    ];
                    $diseaseRules[] = [
                        'nutrient_code' => 'carbohydrate',
                        'maximum' => $goalCarbs,
                        'target_type' => 'clinical_upper_limit',
                        'source' => 'ada_2026',
                        'note' => 'โรคเบาหวาน: แสดงคาร์โบไฮเดรตเป็นเพดานเพื่อติดตาม ไม่ใช่ค่าขั้นต่ำที่ต้องรับให้ครบ',
                    ];
                    $diseaseRules[] = [
                        'nutrient_code' => 'sugar',
                        'maximum' => $goalSugar,
                        'target_type' => 'clinical_upper_limit',
                        'source' => 'ada_2026',
                        'note' => 'โรคเบาหวาน: แสดงน้ำตาลเป็นเพดานสำหรับติดตามร่วมกับแผนการรักษา',
                    ];
                    break;

                case 'hypertension':
                case 'heart-disease':
                    $goalSodium = min($goalSodium, 1500);
                    $appliedConditions[] = [
                        'slug' => $slug,
                        'name' => $disease->name ?? 'โรคความดันโลหิตสูง/หัวใจ',
                        'impact' => 'จำกัดโซเดียมเข้มงวดไม่เกิน 1,500 มก./วัน',
                    ];
                    break;

                case 'kidney':
                    $stage = $disease->pivot?->stage_code ?: 'unknown';
                    $dialysisStatus = $disease->pivot?->dialysis_status ?: 'unknown';
                    $goalSodium = min($goalSodium, 2000);
                    $diseaseRules[] = [
                        'nutrient_code' => 'sodium',
                        'maximum' => 2000,
                        'target_type' => 'upper_limit',
                        'source' => 'kdigo_2024',
                        'note' => "โรคไตระยะ {$stage}: จำกัดโซเดียมต่ำกว่า 2,000 มก./วัน",
                    ];

                    if (in_array($stage, ['G3a', 'G3b', 'G4', 'G5'], true)
                        && $dialysisStatus === 'none') {
                        $proteinTarget = round($weight * 0.8, 1);
                        $goalProtein = min($goalProtein, (int) round($proteinTarget));
                        $diseaseRules[] = [
                            'nutrient_code' => 'protein',
                            'maximum' => $proteinTarget,
                            'target_type' => 'clinical_upper_limit',
                            'source' => 'kdigo_2024',
                            'note' => "CKD {$stage} ที่ยังไม่ฟอกไต: แนะนำให้รักษาโปรตีนประมาณ 0.8 กรัม/กก./วัน และใช้เป็นเพดานแสดงผลในแดชบอร์ด",
                        ];
                    } elseif ($stage === 'unknown') {
                        $warnings[] = [
                            'code' => 'ckd_stage_required',
                            'message' => 'พบโรคไตแต่ยังไม่ได้ระบุระยะ จึงปรับเฉพาะโซเดียมและยังไม่ปรับโปรตีน โพแทสเซียม หรือฟอสฟอรัส',
                        ];
                    } elseif ($stage === 'G5D' || $dialysisStatus !== 'none') {
                        $warnings[] = [
                            'code' => 'ckd_dialysis_manual_target_required',
                            'message' => 'ผู้ใช้ระบุ CKD ระยะ G5D/การฟอกไต ต้องให้ทีมรักษากำหนดโปรตีน โพแทสเซียม และฟอสฟอรัสรายบุคคล ระบบจะไม่ใช้ข้อจำกัดโปรตีนของผู้ที่ยังไม่ฟอกไต',
                        ];
                    }

                    $warnings[] = [
                        'code' => 'ckd_labs_required',
                        'message' => 'เป้าหมายโพแทสเซียมและฟอสฟอรัสต้องอาศัยผลตรวจเลือดและคำแนะนำจากทีมรักษา ไม่ควรปรับจากระยะ CKD เพียงอย่างเดียว',
                    ];
                    $appliedConditions[] = [
                        'slug' => 'kidney',
                        'name' => 'โรคไต',
                        'stage_code' => $stage,
                        'secondary_stage_code' => $disease->pivot?->secondary_stage_code ?: 'unknown',
                        'dialysis_status' => $dialysisStatus,
                        'impact' => $stage === 'unknown'
                            ? 'จำกัดโซเดียม และรอระบุระยะ CKD ก่อนปรับเป้าหมายอื่น'
                            : "ปรับเกณฑ์ตาม CKD ระยะ {$stage} โดยอ้างอิง KDIGO 2024",
                    ];
                    break;

                case 'cholesterol':
                case 'fatty-liver':
                    $fatCap = (int) round(($goalEnergy * 0.25) / 9);
                    $goalFat = min($goalFat, $fatCap);
                    $appliedConditions[] = [
                        'slug' => $slug,
                        'name' => $disease->name ?? 'โรคไขมันในเลือดสูง/ไขมันพอกตับ',
                        'impact' => 'จำกัดไขมันไม่เกิน 25% ของพลังงานรวม',
                    ];
                    $diseaseRules[] = [
                        'nutrient_code' => 'fat',
                        'maximum' => $goalFat,
                        'target_type' => 'clinical_upper_limit',
                        'source' => 'who_healthy_diet',
                        'note' => 'ไขมันรวมถูกปรับเป็นเพดานตามโปรไฟล์สุขภาพ',
                    ];
                    break;

                case 'obesity':
                    $goalEnergy = max(1200, $baseEnergy - 500);
                    $goalProtein = (int) round(($goalEnergy * 0.25) / 4);
                    $goalCarbs = (int) round(($goalEnergy * 0.45) / 4);
                    $goalFat = (int) round(($goalEnergy * 0.30) / 9);
                    $goalSugar = min($goalSugar, 20);
                    $appliedConditions[] = [
                        'slug' => 'obesity',
                        'name' => 'โรคอ้วน',
                        'impact' => 'ปรับลดพลังงานลง 500 kcal/วัน เพื่อช่วยในการควบคุมน้ำหนักอย่างปลอดภัย',
                    ];
                    break;

                case 'gout':
                    $appliedConditions[] = [
                        'slug' => 'gout',
                        'name' => 'โรคเก๊าท์',
                        'impact' => 'ควรหลีกเลี่ยงอาหารที่มีสารพิวรีนสูง เช่น ยอดผัก เครื่องในสัตว์ และเนื้อสัตว์ปีก',
                    ];
                    break;

                case 'gastritis':
                    $appliedConditions[] = [
                        'slug' => 'gastritis',
                        'name' => 'โรคกระเพาะอาหาร',
                        'impact' => 'ควรหลีกเลี่ยงอาหารรสเผ็ดจัด อาหารกรดสูง และทานอาหารตรงเวลา',
                    ];
                    break;
            }
        }

        $hasDiseaseAdjustment = count($appliedConditions) > 0;
        $hasSpecificHealthGoal = $healthGoal['slug'] !== 'general_health';
        $goalMode = match (true) {
            $hasDiseaseAdjustment && $hasSpecificHealthGoal => 'disease_and_health_goal_adjusted',
            $hasDiseaseAdjustment => 'disease_adjusted',
            $hasSpecificHealthGoal => 'health_goal_adjusted',
            default => 'general',
        };

        $goalDetails = $this->nutritionGoalReferenceService->build(
            [
                'energy' => $goalEnergy,
                'protein' => $goalProtein,
                'carbohydrate' => $goalCarbs,
                'fat' => $goalFat,
                'sugar' => $goalSugar,
                'sodium' => $goalSodium,
            ],
            (int) $age,
            $sexForNutrition,
            $weight,
            $tdee,
            $diseaseRules
        );

        $sourceCatalogue = config('nutrition_goals.sources', []);

        return [
            'base_goal' => [
                'energy' => $baseEnergy,
                'protein' => $baseProtein,
                'carbohydrate' => $baseCarbs,
                'fat' => $baseFat,
                'sugar' => $baseSugar,
                'sodium' => $baseSodium,
            ],
            'goal' => [
                'energy' => $goalEnergy,
                'protein' => $goalProtein,
                'carbohydrate' => $goalCarbs,
                'fat' => $goalFat,
                'sugar' => $goalSugar,
                'sodium' => $goalSodium,
            ],
            'goal_mode' => $goalMode,
            'health_goal' => $healthGoal,
            'applied_conditions' => $appliedConditions,
            'warnings' => $warnings,
            'goal_details' => $goalDetails,
            'energy_calculation' => [
                'bmr_kcal' => (int) round($bmr),
                'pal' => $multiplier,
                'tdee_kcal' => (int) round($tdee),
                'sex_for_nutrition' => $sexForNutrition,
                'activity_level' => $activityLevel,
                'sources' => collect(['mifflin_1990', 'fao_pal_2004'])
                    ->map(fn (string $key) => ['code' => $key, ...$sourceCatalogue[$key]])
                    ->values()->all(),
            ],
            'reference_sources' => collect($goalDetails)
                ->pluck('sources')->flatten(1)->unique('code')->values()->all(),
        ];
    }

    /**
     * Normalize the presentation value saved by the existing Flutter profile
     * flow into a stable domain value without adding a second database field.
     */
    private function resolveHealthGoal(mixed $notes): array
    {
        $decoded = is_array($notes) ? $notes : null;
        if (is_string($notes) && trim($notes) !== '') {
            $candidate = json_decode($notes, true);
            $decoded = is_array($candidate) ? $candidate : null;
        }

        $label = trim((string) ($decoded['health_goal'] ?? 'เพื่อสุขภาพที่ดี'));
        $normalized = mb_strtolower($label);

        $slug = match (true) {
            str_contains($normalized, 'เพิ่มน้ำหนัก'),
            str_contains($normalized, 'weight gain') => 'weight_gain',
            str_contains($normalized, 'ควบคุมน้ำหนัก'),
            str_contains($normalized, 'ลดน้ำหนัก'),
            str_contains($normalized, 'weight') => 'weight_management',
            str_contains($normalized, 'ควบคุมน้ำตาล'),
            str_contains($normalized, 'เบาหวาน'),
            str_contains($normalized, 'sugar'),
            str_contains($normalized, 'diabetes') => 'blood_sugar_control',
            str_contains($normalized, 'ลดโซเดียม'),
            str_contains($normalized, 'โรคไต'),
            str_contains($normalized, 'ความดัน'),
            str_contains($normalized, 'sodium') => 'sodium_control',
            str_contains($normalized, 'สร้างกล้าม'),
            str_contains($normalized, 'muscle') => 'muscle_gain',
            default => 'general_health',
        };

        return [
            'slug' => $slug,
            'label' => $label !== '' ? $label : 'เพื่อสุขภาพที่ดี',
        ];
    }
}
