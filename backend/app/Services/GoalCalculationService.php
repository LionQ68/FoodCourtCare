<?php

namespace App\Services;

use App\Models\User;

class GoalCalculationService
{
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
        $gender = strtolower($healthProfile?->gender ?? 'male');
        $activityLevel = $healthProfile?->activity_level ?? 'moderately_active';

        // 2. Mifflin-St Jeor BMR Calculation
        if ($gender === 'female') {
            $bmr = (10 * $weight) + (6.25 * $height) - (5 * $age) - 161;
        } else {
            $bmr = (10 * $weight) + (6.25 * $height) - (5 * $age) + 5;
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
                    $proteinCap = (int) round(max(35, $weight * 0.8));
                    $goalProtein = min($goalProtein, $proteinCap);
                    $goalSodium = min($goalSodium, 1500);
                    $appliedConditions[] = [
                        'slug' => 'kidney',
                        'name' => 'โรคไต',
                        'impact' => "จำกัดโปรตีนไม่เกิน {$goalProtein} กรัม/วัน (0.8g/kg) และโซเดียมไม่เกิน 1,500 มก.",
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
