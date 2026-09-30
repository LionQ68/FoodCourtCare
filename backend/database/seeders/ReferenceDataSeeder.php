<?php

namespace Database\Seeders;

use App\Models\Allergen;
use App\Models\Category;
use App\Models\Disease;
use App\Models\Role;
use App\Models\TasteTag;
use Illuminate\Database\Seeder;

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
            ['name' => 'โรคเบาหวาน (Diabetes)', 'slug' => 'diabetes', 'description' => 'โรคเบาหวาน'],
            ['name' => 'โรคความดันโลหิตสูง (Hypertension)', 'slug' => 'hypertension', 'description' => 'โรคความดันโลหิตสูง'],
            ['name' => 'โรคไต (Kidney Disease)', 'slug' => 'kidney', 'description' => 'โรคไต'],
            ['name' => 'โรคไขมันในเลือดสูง (High Cholesterol)', 'slug' => 'cholesterol', 'description' => 'โรคไขมันในเลือดสูง'],
            ['name' => 'โรคเก๊าท์ (Gout)', 'slug' => 'gout', 'description' => 'โรคเก๊าท์'],
            ['name' => 'โรคหัวใจ (Heart Disease)', 'slug' => 'heart-disease', 'description' => 'โรคหัวใจ'],
            ['name' => 'โรคอ้วน (Obesity)', 'slug' => 'obesity', 'description' => 'โรคอ้วน'],
            ['name' => 'โรคไขมันพอกตับ (Fatty Liver)', 'slug' => 'fatty-liver', 'description' => 'โรคไขมันพอกตับ'],
            ['name' => 'โรคกระเพาะอาหาร (Gastritis)', 'slug' => 'gastritis', 'description' => 'โรคกระเพาะอาหาร'],
            ['name' => 'โรคภูมิแพ้อาหาร (Food Allergy)', 'slug' => 'food-allergy', 'description' => 'โรคภูมิแพ้อาหาร'],
            ['name' => 'ภาวะก่อนเบาหวาน (Prediabetes)', 'slug' => 'prediabetes', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'โรคหลอดเลือดสมอง (Stroke)', 'slug' => 'stroke', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'ภาวะโลหิตจาง (Anemia)', 'slug' => 'anemia', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'โรคกระดูกพรุน (Osteoporosis)', 'slug' => 'osteoporosis', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'โรคกรดไหลย้อน (GERD)', 'slug' => 'gerd', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'โรคลำไส้แปรปรวน (IBS)', 'slug' => 'ibs', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'โรคเซลิแอค (Celiac Disease)', 'slug' => 'celiac-disease', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ควรเลือกธัญพืชที่มีกลูเตนในสารก่อภูมิแพ้ร่วมด้วย'],
            ['name' => 'ภาวะไทรอยด์ทำงานต่ำ (Hypothyroidism)', 'slug' => 'hypothyroidism', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
            ['name' => 'ภาวะไทรอยด์ทำงานเกิน (Hyperthyroidism)', 'slug' => 'hyperthyroidism', 'description' => 'บันทึกในโปรไฟล์สุขภาพ; ยังไม่ใช้เป็นเกณฑ์คัดกรองอัตโนมัติ'],
        ])->each(fn (array $disease) => Disease::query()->updateOrCreate(
            ['slug' => $disease['slug']],
            ['name' => $disease['name'], 'description' => $disease['description']]
        ));

        collect([
            ['name' => 'ถั่วลิสง (Peanut)', 'slug' => 'peanut', 'description' => 'ถั่วลิสง'],
            ['name' => 'อาหารทะเล (Seafood)', 'slug' => 'seafood', 'description' => 'อาหารทะเล'],
            ['name' => 'นม (Milk)', 'slug' => 'milk', 'description' => 'นม'],
            ['name' => 'ไข่ (Egg)', 'slug' => 'egg', 'description' => 'ไข่'],
            ['name' => 'ถั่วเหลือง (Soy)', 'slug' => 'soy', 'description' => 'ถั่วเหลือง'],
            ['name' => 'แป้งสาลี (Wheat)', 'slug' => 'wheat', 'description' => 'แป้งสาลี'],
            ['name' => 'กุ้ง (Shrimp)', 'slug' => 'shrimp', 'description' => 'กุ้ง'],
            ['name' => 'ปลา (Fish)', 'slug' => 'fish', 'description' => 'ปลา'],
            ['name' => 'หอยและสัตว์ทะเลเปลือกแข็ง (Shellfish)', 'slug' => 'shellfish', 'description' => 'หอยและสัตว์ทะเลเปลือกแข็ง'],
            ['name' => 'งา (Sesame)', 'slug' => 'sesame', 'description' => 'งา'],
            ['name' => 'ถั่วเปลือกแข็ง (Tree Nuts)', 'slug' => 'tree-nut', 'description' => 'เช่น อัลมอนด์ เม็ดมะม่วงหิมพานต์ วอลนัท และพิสตาชิโอ'],
            ['name' => 'สัตว์น้ำเปลือกแข็ง (Crustaceans)', 'slug' => 'crustacean', 'description' => 'เช่น กุ้ง ปู กั้ง และล็อบสเตอร์'],
            ['name' => 'หอยและหมึก (Molluscs)', 'slug' => 'mollusc', 'description' => 'เช่น หอยนางรม หอยแมลงภู่ หอยเชลล์ ปลาหมึก และหมึกยักษ์'],
            ['name' => 'ขึ้นฉ่าย (Celery)', 'slug' => 'celery', 'description' => 'ขึ้นฉ่ายและผลิตภัณฑ์จากขึ้นฉ่าย'],
            ['name' => 'มัสตาร์ด (Mustard)', 'slug' => 'mustard', 'description' => 'มัสตาร์ดและผลิตภัณฑ์จากมัสตาร์ด'],
            ['name' => 'ซัลไฟต์ (Sulphites)', 'slug' => 'sulfite', 'description' => 'ซัลเฟอร์ไดออกไซด์และซัลไฟต์'],
            ['name' => 'ถั่วลูพิน (Lupin)', 'slug' => 'lupin', 'description' => 'ถั่วลูพินและผลิตภัณฑ์จากถั่วลูพิน'],
            ['name' => 'ธัญพืชที่มีกลูเตน (Gluten Cereals)', 'slug' => 'gluten-cereal', 'description' => 'เช่น ข้าวสาลี ข้าวไรย์ ข้าวบาร์เลย์ และผลิตภัณฑ์ที่มีกลูเตน'],
        ])->each(fn (array $allergen) => Allergen::query()->updateOrCreate(
            ['slug' => $allergen['slug']],
            ['name' => $allergen['name'], 'description' => $allergen['description']]
        ));

        collect([
            ['id' => 1, 'name' => 'อาหารเพื่อสุขภาพ', 'slug' => 'healthy-food'],
            ['id' => 2, 'name' => 'อาหารตามสั่ง', 'slug' => 'made-to-order'],
            ['id' => 6, 'name' => 'อาหารเหนือ', 'slug' => 'northern-food'],
            ['id' => 9, 'name' => 'ข้าวราดแกง', 'slug' => 'curry-on-rice'],
            ['id' => 10, 'name' => 'ก๋วยเตี๋ยวและเส้น', 'slug' => 'noodles'],
            ['id' => 12, 'name' => 'ของทานเล่น', 'slug' => 'snacks'],
            ['id' => 13, 'name' => 'เครื่องดื่มและของหวาน', 'slug' => 'drinks-desserts'],
        ])->each(fn (array $cat) => Category::query()->updateOrCreate(
            ['id' => $cat['id']],
            ['name' => $cat['name'], 'slug' => $cat['slug'], 'description' => $cat['name'], 'is_active' => true]
        ));

        collect(['เผ็ด', 'หวาน', 'เค็ม', 'จืด'])
            ->each(fn (string $name, int $index) => TasteTag::query()->updateOrCreate(
                ['slug' => 'taste-'.($index + 1)],
                ['name' => $name]
            ));
    }
}
