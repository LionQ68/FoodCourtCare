<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            ReferenceDataSeeder::class,
            UserSeeder::class,
            VendorMenuSeeder::class,
            HealthProfileSeeder::class,
            OrderSeeder::class,
            EngagementSeeder::class,
            NotificationRecommendationSeeder::class,
        ]);
    }
}
