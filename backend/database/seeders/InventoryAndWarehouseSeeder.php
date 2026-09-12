<?php

namespace Database\Seeders;

use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\InventoryItem;
use App\Models\InventoryTransaction;
use App\Models\MeasurementUnit;
use App\Models\PurchaseOrder;
use App\Models\PurchaseOrderItem;
use App\Models\Supplier;
use App\Models\User;
use App\Models\Warehouse;
use Carbon\Carbon;
use Illuminate\Database\Seeder;

class InventoryAndWarehouseSeeder extends Seeder
{
    public function run(): void
    {
        // 1. Fetch Measurement Units
        $seededUnits = [];
        foreach (MeasurementUnit::query()->get() as $mu) {
            $seededUnits[$mu->symbol] = $mu;
        }

        // 2. Fetch Ingredient Categories
        $seededCategories = [];
        foreach (IngredientCategory::query()->get() as $ic) {
            $seededCategories[$ic->name] = $ic;
        }

        // 3. Seed Suppliers (20+)
        $suppliers = [];
        for ($i = 1; $i <= 22; $i++) {
            $suppliers[] = Supplier::query()->create([
                'name' => "บริษัท ซัพพลายเออร์อาหารไทย จำกัด (สาขา {$i})",
                'contact_person' => "ผู้ติดต่อที่ {$i}",
                'phone' => '08'.str_pad((string) $i, 8, '0', STR_PAD_LEFT),
                'email' => "supplier{$i}@example.com",
                'address' => "เลขที่ {$i}/{$i} ถนนสุขุมวิท กรุงเทพฯ",
                'tax_id' => '12345678901'.str_pad((string) $i, 2, '0', STR_PAD_LEFT),
                'notes' => "ซัพพลายเออร์หลักของวัตถุดิบและอุปกรณ์จัดส่งอาหารกลุ่ม {$i}",
                'is_active' => true,
            ]);
        }

        // 4. Seed Warehouses
        $mainWh = Warehouse::query()->create([
            'name' => 'คลังสินค้าหลัก (Main Warehouse)',
            'code' => 'WH-MAIN',
            'description' => 'คลังสินค้าหลักสำหรับเก็บรักษาวัตถุดิบแห้งและของแห้งปริมาณมาก',
            'is_active' => true,
        ]);

        $kitchenWh = Warehouse::query()->create([
            'name' => 'คลังครัวเตา (Kitchen)',
            'code' => 'WH-KITCHEN',
            'description' => 'พื้นที่จัดเก็บวัตถุดิบพร้อมปรุง ณ คอนเซปต์ครัว',
            'is_active' => true,
        ]);

        $coldWh = Warehouse::query()->create([
            'name' => 'ห้องเย็นรักษาอุณหภูมิ (Cold Storage)',
            'code' => 'WH-COLD',
            'description' => 'ตู้แช่รักษาความเย็นจัดสำหรับเก็บรักษาเนื้อสัตว์และผักสดถนอมอาหาร',
            'is_active' => true,
        ]);

        $warehouses = [$mainWh, $kitchenWh, $coldWh];

        // 5. Update existing Ingredients (add SKU/Supplier details, maximum stock)
        $allIngredients = Ingredient::query()->get();
        $adminUser = User::query()->whereHas('role', function ($q) {
            $q->where('slug', 'admin');
        })->first();
        $adminId = $adminUser ? $adminUser->id : null;

        $index = 1;
        foreach ($allIngredients as $ing) {
            $catName = 'อื่นๆ (Others)';
            $nameLower = mb_strtolower($ing->name);
            if (str_contains($nameLower, 'ไก่') || str_contains($nameLower, 'หมู') || str_contains($nameLower, 'เนื้อวัว')) {
                $catName = 'เนื้อสัตว์ (Meat)';
            } elseif (str_contains($nameLower, 'กุ้ง') || str_contains($nameLower, 'หมึก') || str_contains($nameLower, 'ปลา') || str_contains($nameLower, 'หอย')) {
                $catName = 'อาหารทะเล (Seafood)';
            } elseif (str_contains($nameLower, 'กระเทียม') || str_contains($nameLower, 'พริก') || str_contains($nameLower, 'กะเพรา') || str_contains($nameLower, 'หอม') || str_contains($nameLower, 'ผัก') || str_contains($nameLower, 'ตะไคร้') || str_contains($nameLower, 'ข่า') || str_contains($nameLower, 'มะนาว') || str_contains($nameLower, 'แตงกวา') || str_contains($nameLower, 'มะเขือเทศ')) {
                $catName = 'ผักสด (Vegetables)';
            } elseif (str_contains($nameLower, 'ซีอิ๊ว') || str_contains($nameLower, 'ซอส') || str_contains($nameLower, 'น้ำปลา') || str_contains($nameLower, 'น้ำเชื่อม') || str_contains($nameLower, 'นมข้น')) {
                $catName = 'ซอสและน้ำปรุง (Sauces)';
            } elseif (str_contains($nameLower, 'เกลือ') || str_contains($nameLower, 'น้ำตาล') || str_contains($nameLower, 'พริกไทย') || str_contains($nameLower, 'ชูรส')) {
                $catName = 'เครื่องปรุงรส (Seasonings)';
            } elseif (str_contains($nameLower, 'กาแฟ') || str_contains($nameLower, 'ชา') || str_contains($nameLower, 'น้ำสะอาด') || str_contains($nameLower, 'โซดา') || str_contains($nameLower, 'นมสด')) {
                $catName = 'เครื่องดื่ม (Beverages)';
            } elseif (str_contains($nameLower, 'ไข่') || str_contains($nameLower, 'ชีส') || str_contains($nameLower, 'เนย')) {
                $catName = 'ไข่และไดรี่ (Dairy)';
            } elseif (str_contains($nameLower, 'ปูอัด') || str_contains($nameLower, 'เต้าหู้') || str_contains($nameLower, 'ลูกชิ้น')) {
                $catName = 'วัตถุดิบแปรรูป (Processed)';
            }

            $supplier = $suppliers[array_rand($suppliers)];

            $ing->update([
                'barcode' => '8850000'.str_pad((string) $ing->id, 6, '0', STR_PAD_LEFT),
                'supplier' => $supplier->name,
            ]);

            // 6. Generate stock for each ingredient in all three warehouses
            foreach ($warehouses as $wh) {
                $qty = 0.00;
                if ($wh->code === 'WH-MAIN') {
                    $qty = fake()->numberBetween(1000, 5000);
                } elseif ($wh->code === 'WH-COLD' && ($catName === 'เนื้อสัตว์ (Meat)' || $catName === 'อาหารทะเล (Seafood)')) {
                    $qty = fake()->numberBetween(500, 2000);
                } elseif ($wh->code === 'WH-KITCHEN') {
                    $qty = fake()->numberBetween(100, 500);
                }

                if ($qty > 0) {
                    $cost = (float) $ing->default_cost;

                    $inventoryItem = InventoryItem::query()->create([
                        'warehouse_id' => $wh->id,
                        'ingredient_id' => $ing->id,
                        'quantity' => $qty,
                        'reserved_quantity' => 0.00,
                        'available_quantity' => $qty,
                        'average_cost' => $cost,
                        'last_cost' => $cost,
                    ]);

                    // Generate INITIAL Inventory Transaction
                    InventoryTransaction::query()->create([
                        'warehouse_id' => $wh->id,
                        'ingredient_id' => $ing->id,
                        'transaction_type' => 'INITIAL',
                        'quantity' => $qty,
                        'before_quantity' => 0.00,
                        'after_quantity' => $qty,
                        'unit_cost' => $cost,
                        'remark' => 'ยอดยกมาเริ่มต้นสำหรับคลังสินค้า',
                        'created_by' => $adminId,
                    ]);
                }
            }
        }

        // 7. Generate Purchase Orders & purchase items
        for ($k = 1; $k <= 10; $k++) {
            $supplier = $suppliers[array_rand($suppliers)];
            $warehouse = $warehouses[array_rand($warehouses)];
            $status = fake()->randomElement(['PENDING', 'APPROVED', 'RECEIVED', 'CANCELLED']);

            $date = Carbon::now()->subDays(15 - $k);
            $poNumber = sprintf('PO-%s-%04d', $date->format('Ymd'), $k);

            $po = PurchaseOrder::query()->create([
                'supplier_id' => $supplier->id,
                'warehouse_id' => $warehouse->id,
                'po_number' => $poNumber,
                'status' => $status,
                'discount' => fake()->randomElement([0, 0, 50, 100]),
                'tax' => fake()->randomElement([0, 70, 150]),
                'ordered_at' => $date,
                'received_at' => $status === 'RECEIVED' ? $date->copy()->addHours(24) : null,
                'notes' => "ใบสั่งซื้อถนอมอาหารชุดปกติประจำรอบสัปดาห์ที่ {$k}",
                'created_at' => $date,
            ]);

            $randomIngredients = $allIngredients->random(fake()->numberBetween(3, 5));
            $subtotal = 0.00;

            foreach ($randomIngredients as $ing) {
                $qty = fake()->numberBetween(50, 200);
                $cost = (float) $ing->default_cost;
                $total = $qty * $cost;
                $subtotal += $total;

                $poItem = PurchaseOrderItem::query()->create([
                    'purchase_order_id' => $po->id,
                    'ingredient_id' => $ing->id,
                    'quantity' => $qty,
                    'received_quantity' => $status === 'RECEIVED' ? $qty : 0.00,
                    'unit_cost' => $cost,
                    'total_cost' => $total,
                ]);

                if ($status === 'RECEIVED') {
                    $stock = InventoryItem::query()
                        ->where('warehouse_id', $warehouse->id)
                        ->where('ingredient_id', $ing->id)
                        ->first();

                    $before = $stock ? (float) $stock->quantity : 0.00;
                    $after = $before + $qty;

                    if ($stock) {
                        $stock->update([
                            'quantity' => $after,
                            'available_quantity' => $after - (float) $stock->reserved_quantity,
                            'last_cost' => $cost,
                        ]);
                    } else {
                        InventoryItem::query()->create([
                            'warehouse_id' => $warehouse->id,
                            'ingredient_id' => $ing->id,
                            'quantity' => $after,
                            'reserved_quantity' => 0.00,
                            'available_quantity' => $after,
                            'average_cost' => $cost,
                            'last_cost' => $cost,
                        ]);
                    }

                    InventoryTransaction::query()->create([
                        'warehouse_id' => $warehouse->id,
                        'ingredient_id' => $ing->id,
                        'transaction_type' => 'PURCHASE',
                        'quantity' => $qty,
                        'before_quantity' => $before,
                        'after_quantity' => $after,
                        'unit_cost' => $cost,
                        'reference_type' => 'PurchaseOrder',
                        'reference_id' => $po->id,
                        'remark' => "รับสินค้าใบสั่งซื้อหมายเลข {$po->po_number}",
                        'created_by' => $adminId,
                        'created_at' => $po->received_at,
                    ]);
                }
            }

            $discount = (float) $po->discount;
            $tax = (float) $po->tax;
            $po->update([
                'subtotal' => $subtotal,
                'grand_total' => $subtotal - $discount + $tax,
            ]);
        }
    }
}
