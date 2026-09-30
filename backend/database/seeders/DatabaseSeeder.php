<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            NutritionSourceSeeder::class,
            ReferenceDataSeeder::class,
            UserSeeder::class,
            DemoDataSeeder::class,
            KitchenStationSeeder::class,
            IngredientAndRecipeSeeder::class,
            ExistingMenuRecipeTemplateSeeder::class,
            RealisticMenuNutritionSeeder::class,
            InventoryAndWarehouseSeeder::class,
            HealthProfileSeeder::class,
            OrderSeeder::class,
            EatingHistorySeeder::class,
            EngagementSeeder::class,
            NotificationRecommendationSeeder::class,
            DatabaseMediaSeeder::class,
        ]);
    }
}
