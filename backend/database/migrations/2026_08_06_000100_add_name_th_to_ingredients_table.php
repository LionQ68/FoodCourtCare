<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('ingredients', function (Blueprint $table) {
            $table->string('name_th', 150)->nullable()->after('name')->index();
        });

        $thaiNames = [
            'Chicken Breast' => 'อกไก่',
            'Chicken Thigh' => 'สะโพกไก่',
            'Minced Pork' => 'หมูสับ',
            'Pork Belly' => 'หมูสามชั้น',
            'Rice' => 'ข้าวสวย',
            'Jasmine Rice' => 'ข้าวหอมมะลิ',
            'Egg' => 'ไข่ไก่',
            'Cooking Oil' => 'น้ำมันพืช',
            'Garlic' => 'กระเทียม',
            'Soy Sauce' => 'ซีอิ๊วขาว',
            'Fish Sauce' => 'น้ำปลา',
            'Oyster Sauce' => 'ซอสหอยนางรม',
            'Onion' => 'หอมหัวใหญ่',
            'Sugar' => 'น้ำตาล',
            'Salt' => 'เกลือ',
            'Pepper' => 'พริกไทย',
            'Milk' => 'นมสด',
            'Butter' => 'เนย',
            'Shrimp' => 'กุ้ง',
            'Broccoli' => 'บรอกโคลี',
            'Carrot' => 'แครอท',
            'Cabbage' => 'กะหล่ำปลี',
            'Basil' => 'ใบกะเพรา',
        ];

        DB::table('ingredients')
            ->select(['id', 'name', 'name_th'])
            ->whereNull('vendor_id')
            ->whereIn('name', array_keys($thaiNames))
            ->orderBy('id')
            ->get()
            ->each(function (object $ingredient) use ($thaiNames): void {
                if (! array_key_exists($ingredient->name, $thaiNames)) {
                    return;
                }

                if ($ingredient->name_th !== null && trim((string) $ingredient->name_th) !== '') {
                    return;
                }

                DB::table('ingredients')
                    ->where('id', $ingredient->id)
                    ->whereNull('vendor_id')
                    ->where(function ($query) {
                        $query->whereNull('name_th')->orWhere('name_th', '');
                    })
                    ->update(['name_th' => $thaiNames[$ingredient->name]]);
            });
    }

    public function down(): void
    {
        Schema::table('ingredients', function (Blueprint $table) {
            $table->dropIndex(['name_th']);
            $table->dropColumn('name_th');
        });
    }
};
