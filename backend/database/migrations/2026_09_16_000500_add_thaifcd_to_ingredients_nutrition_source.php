<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::statement("ALTER TABLE `ingredients` MODIFY COLUMN `nutrition_source` ENUM('USDA', 'ThaiFDA', 'ThaiFCD', 'AI', 'Manual') DEFAULT 'Manual'");
    }

    public function down(): void
    {
        DB::statement("ALTER TABLE `ingredients` MODIFY COLUMN `nutrition_source` ENUM('USDA', 'ThaiFDA', 'AI', 'Manual') DEFAULT 'Manual'");
    }
};
