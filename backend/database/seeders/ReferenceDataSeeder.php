<?php

namespace Database\Seeders;

use App\Models\Allergen;
use App\Models\Category;
use App\Models\Disease;
use App\Models\Role;
use App\Models\TasteTag;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

class ReferenceDataSeeder extends Seeder
{
    public function run(): void
    {
        collect([
            ['name' => 'Admin', 'slug' => 'admin'],
            ['name' => 'Vendor', 'slug' => 'vendor'],
            ['name' => 'Member', 'slug' => 'member'],
        ])->each(fn (array $role) => Role::query()->updateOrCreate(['slug' => $role['slug']], $role));

        collect([
            'Diabetes',
            'Hypertension',
            'Kidney Disease',
            'Heart Disease',
            'High Cholesterol',
            'Obesity',
            'Gout',
            'Fatty Liver',
            'Gastritis',
            'Food Allergy',
        ])->each(fn (string $name) => Disease::query()->updateOrCreate(
            ['slug' => Str::slug($name)],
            ['name' => $name, 'description' => fake()->sentence()]
        ));

        collect([
            'Peanut',
            'Seafood',
            'Milk',
            'Egg',
            'Soy',
            'Wheat',
            'Shrimp',
            'Fish',
            'Shellfish',
            'Sesame',
        ])->each(fn (string $name) => Allergen::query()->updateOrCreate(
            ['slug' => Str::slug($name)],
            ['name' => $name, 'description' => fake()->sentence()]
        ));

        collect([
            'อาหารตามสั่ง',
            'ก๋วยเตี๋ยว',
            'ข้าวแกง',
            'อาหารคลีน',
            'สลัด',
            'เครื่องดื่ม',
            'ของหวาน',
            'อาหารอีสาน',
        ])->each(fn (string $name, int $index) => Category::query()->updateOrCreate(
            ['slug' => 'category-' . ($index + 1)],
            ['name' => $name, 'description' => fake()->sentence(), 'is_active' => true]
        ));

        collect(['เผ็ด', 'หวาน', 'เค็ม', 'จืด'])
            ->each(fn (string $name, int $index) => TasteTag::query()->updateOrCreate(
                ['slug' => 'taste-' . ($index + 1)],
                ['name' => $name]
            ));
    }
}
