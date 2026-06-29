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
            $height = fake()->randomFloat(2, 150, 190);
            $weight = fake()->randomFloat(2, 45, 105);
            $bmi = round($weight / (($height / 100) ** 2), 2);

            HealthProfile::query()->updateOrCreate(
                ['user_id' => $member->id],
                [
                    'age' => fake()->numberBetween(18, 72),
                    'weight' => $weight,
                    'height' => $height,
                    'bmi' => $bmi,
                    'notes' => fake()->optional(0.55)->randomElement([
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
