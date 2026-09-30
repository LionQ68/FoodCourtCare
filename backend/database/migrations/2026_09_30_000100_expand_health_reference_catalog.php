<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        $now = now();

        foreach ([
            ['name' => 'ภาวะก่อนเบาหวาน (Prediabetes)', 'slug' => 'prediabetes', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'โรคหลอดเลือดสมอง (Stroke)', 'slug' => 'stroke', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'ภาวะโลหิตจาง (Anemia)', 'slug' => 'anemia', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'โรคกระดูกพรุน (Osteoporosis)', 'slug' => 'osteoporosis', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'โรคกรดไหลย้อน (GERD)', 'slug' => 'gerd', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'โรคลำไส้แปรปรวน (IBS)', 'slug' => 'ibs', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'โรคเซลิแอค (Celiac Disease)', 'slug' => 'celiac-disease', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ควรเลือกธัญพืชที่มีกลูเตนในสารก่อภูมิแพ้ร่วมด้วย'],
            ['name' => 'ภาวะไทรอยด์ทำงานต่ำ (Hypothyroidism)', 'slug' => 'hypothyroidism', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'ภาวะไทรอยด์ทำงานเกิน (Hyperthyroidism)', 'slug' => 'hyperthyroidism', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
        ] as $disease) {
            DB::table('diseases')->updateOrInsert(
                ['slug' => $disease['slug']],
                $disease + ['created_at' => $now, 'updated_at' => $now]
            );
        }

        foreach ([
            ['name' => 'ถั่วเปลือกแข็ง (Tree Nuts)', 'slug' => 'tree-nut', 'description' => 'เช่น อัลมอนด์ เม็ดมะม่วงหิมพานต์ วอลนัท และพิสตาชิโอ'],
            ['name' => 'สัตว์น้ำเปลือกแข็ง (Crustaceans)', 'slug' => 'crustacean', 'description' => 'เช่น กุ้ง ปู กั้ง และล็อบสเตอร์'],
            ['name' => 'หอยและหมึก (Molluscs)', 'slug' => 'mollusc', 'description' => 'เช่น หอยนางรม หอยแมลงภู่ หอยเชลล์ ปลาหมึก และหมึกยักษ์'],
            ['name' => 'ขึ้นฉ่าย (Celery)', 'slug' => 'celery', 'description' => 'ขึ้นฉ่ายและผลิตภัณฑ์จากขึ้นฉ่าย'],
            ['name' => 'มัสตาร์ด (Mustard)', 'slug' => 'mustard', 'description' => 'มัสตาร์ดและผลิตภัณฑ์จากมัสตาร์ด'],
            ['name' => 'ซัลไฟต์ (Sulphites)', 'slug' => 'sulfite', 'description' => 'ซัลเฟอร์ไดออกไซด์และซัลไฟต์'],
            ['name' => 'ถั่วลูพิน (Lupin)', 'slug' => 'lupin', 'description' => 'ถั่วลูพินและผลิตภัณฑ์จากถั่วลูพิน'],
            ['name' => 'ธัญพืชที่มีกลูเตน (Gluten Cereals)', 'slug' => 'gluten-cereal', 'description' => 'เช่น ข้าวสาลี ข้าวไรย์ ข้าวบาร์เลย์ และผลิตภัณฑ์ที่มีกลูเตน'],
        ] as $allergen) {
            DB::table('allergens')->updateOrInsert(
                ['slug' => $allergen['slug']],
                $allergen + ['created_at' => $now, 'updated_at' => $now]
            );
        }
    }

    public function down(): void
    {
        // Intentionally retained: health-profile reference rows can be linked
        // to users and removing them during rollback would delete user choices.
    }
};
