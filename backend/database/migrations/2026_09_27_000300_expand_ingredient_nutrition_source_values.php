<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::statement("ALTER TABLE `ingredients` MODIFY COLUMN `nutrition_source` ENUM('USDA', 'ThaiFDA', 'ThaiFCD', 'MEXT', 'Manufacturer', 'ReferenceRule', 'AI', 'Manual') DEFAULT 'Manual'");
    }

    public function down(): void
    {
        DB::table('ingredients')
            ->whereIn('nutrition_source', ['MEXT', 'Manufacturer', 'ReferenceRule'])
            ->update(['nutrition_source' => 'Manual']);

        DB::statement("ALTER TABLE `ingredients` MODIFY COLUMN `nutrition_source` ENUM('USDA', 'ThaiFDA', 'ThaiFCD', 'AI', 'Manual') DEFAULT 'Manual'");
    }
};
