<?php

namespace Database\Seeders;

use App\Models\Allergen;
use App\Models\Disease;
use App\Models\HealthProfile;
use App\Models\User;
use Illuminate\Database\Seeder;

class HealthProfileSeeder extends Seeder
{
    public function run(): void
    {
        $members = User::query()
            ->whereHas('role', fn ($query) => $query->where('slug', 'member'))
            ->get();
        $diseases = Disease::query()->get();
        $allergens = Allergen::query()->get();

        foreach ($members as $member) {
            $isMember01 = $member->email === 'member01@foodcourtcare.test';

            $height = $isMember01 ? 160 : fake()->randomFloat(2, 150, 190);
            $weight = $isMember01 ? 50 : fake()->randomFloat(2, 45, 105);
            $bmi = round($weight / (($height / 100) ** 2), 2);
            $age = $isMember01 ? 25 : fake()->numberBetween(18, 72);
            $gender = $isMember01 ? 'female' : fake()->randomElement(['male', 'female']);
            $activity = $isMember01 ? 'moderately_active' : fake()->randomElement(['sedentary', 'lightly_active', 'moderately_active', 'very_active']);

            HealthProfile::query()->updateOrCreate(
                ['user_id' => $member->id],
                [
                    'age' => $age,
                    'weight' => $weight,
                    'height' => $height,
                    'bmi' => $bmi,
                    'gender' => $gender,
                    'activity_level' => $activity,
                    'notes' => $isMember01 ? 'ต้องการควบคุมแคลอรีและโซเดียม' : fake()->optional(0.55)->randomElement([
                        'ต้องการลดหวานและลดโซเดียม',
                        'เน้นโปรตีนสูง ไขมันต่ำ',
                        'หลีกเลี่ยงอาหารทอดช่วงเย็น',
                        'ควบคุมน้ำหนักและน้ำตาล',
                    ]),
                ]
            );

            $member->diseases()->sync(
                $diseases->random(fake()->numberBetween(0, 3))
                    ->mapWithKeys(fn ($disease) => [$disease->id => ['severity' => fake()->randomElement(['mild', 'moderate', 'severe'])]])
                    ->all()
            );

            $member->allergens()->sync(
                $allergens->random(fake()->numberBetween(0, 2))
                    ->mapWithKeys(fn ($allergen) => [$allergen->id => ['severity' => fake()->randomElement(['mild', 'moderate', 'severe'])]])
                    ->all()
            );
        }
    }
}
