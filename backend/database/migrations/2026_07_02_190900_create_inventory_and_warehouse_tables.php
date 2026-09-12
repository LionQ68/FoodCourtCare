<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('measurement_units', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('symbol')->unique();
            $table->string('base_unit')->nullable();
            $table->decimal('conversion_factor', 12, 4)->default(1.0000);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::create('ingredient_categories', function (Blueprint $table) {
            $table->id();
            $table->string('name')->unique();
            $table->text('description')->nullable();
            $table->timestamps();
        });

        Schema::create('suppliers', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('contact_person')->nullable();
            $table->string('phone')->nullable();
            $table->string('email')->nullable();
            $table->text('address')->nullable();
            $table->string('tax_id')->nullable();
            $table->text('notes')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::table('ingredients', function (Blueprint $table) {
            $table->dropColumn(['category', 'unit']);

            $table->foreignId('measurement_unit_id')->nullable()->after('slug')->constrained('measurement_units')->nullOnDelete();
            $table->foreignId('ingredient_category_id')->nullable()->after('measurement_unit_id')->constrained('ingredient_categories')->nullOnDelete();
            $table->string('sku')->nullable()->unique()->after('slug');
            $table->string('barcode')->nullable()->after('sku');
            $table->decimal('maximum_stock', 8, 2)->default(0.00)->after('minimum_stock');
            $table->decimal('reorder_point', 8, 2)->default(0.00)->after('maximum_stock');
            $table->foreignId('preferred_supplier_id')->nullable()->after('reorder_point')->constrained('suppliers')->nullOnDelete();
            $table->string('storage_location')->nullable()->after('preferred_supplier_id');
            $table->boolean('is_track_inventory')->default(true)->after('storage_location');
        });

        Schema::create('warehouses', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('code')->unique();
            $table->text('address')->nullable();
            $table->text('description')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::create('inventory_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('warehouse_id')->constrained('warehouses')->cascadeOnDelete();
            $table->foreignId('ingredient_id')->constrained('ingredients')->cascadeOnDelete();
            $table->decimal('quantity', 12, 2)->default(0.00);
            $table->decimal('reserved_quantity', 12, 2)->default(0.00);
            $table->decimal('available_quantity', 12, 2)->default(0.00);
            $table->decimal('average_cost', 12, 2)->default(0.00);
            $table->decimal('last_cost', 12, 2)->default(0.00);
            $table->timestamps();

            $table->unique(['warehouse_id', 'ingredient_id']);
        });

        Schema::create('inventory_transactions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('warehouse_id')->constrained('warehouses')->cascadeOnDelete();
            $table->foreignId('ingredient_id')->constrained('ingredients')->cascadeOnDelete();
            $table->string('transaction_type'); // INITIAL, PURCHASE, ADJUSTMENT, TRANSFER_IN, TRANSFER_OUT, RETURN, WASTE, EXPIRED, MANUAL
            $table->decimal('quantity', 12, 2);
            $table->decimal('before_quantity', 12, 2);
            $table->decimal('after_quantity', 12, 2);
            $table->decimal('unit_cost', 12, 2)->default(0.00);
            $table->string('reference_type')->nullable(); // PurchaseOrder, etc.
            $table->unsignedBigInteger('reference_id')->nullable();
            $table->text('remark')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
        });

        Schema::create('purchase_orders', function (Blueprint $table) {
            $table->id();
            $table->foreignId('supplier_id')->constrained('suppliers')->cascadeOnDelete();
            $table->foreignId('warehouse_id')->constrained('warehouses')->cascadeOnDelete();
            $table->string('po_number')->unique();
            $table->string('status')->default('PENDING'); // PENDING, APPROVED, RECEIVED, CANCELLED
            $table->decimal('subtotal', 12, 2)->default(0.00);
            $table->decimal('discount', 12, 2)->default(0.00);
            $table->decimal('tax', 12, 2)->default(0.00);
            $table->decimal('grand_total', 12, 2)->default(0.00);
            $table->timestamp('ordered_at')->nullable();
            $table->timestamp('received_at')->nullable();
            $table->text('notes')->nullable();
            $table->timestamps();
        });

        Schema::create('purchase_order_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('purchase_order_id')->constrained('purchase_orders')->cascadeOnDelete();
            $table->foreignId('ingredient_id')->constrained('ingredients')->cascadeOnDelete();
            $table->decimal('quantity', 12, 2);
            $table->decimal('received_quantity', 12, 2)->default(0.00);
            $table->decimal('unit_cost', 12, 2);
            $table->decimal('total_cost', 12, 2);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('purchase_order_items');
        Schema::dropIfExists('purchase_orders');
        Schema::dropIfExists('inventory_transactions');
        Schema::dropIfExists('inventory_items');
        Schema::dropIfExists('warehouses');

        Schema::table('ingredients', function (Blueprint $table) {
            $table->dropForeign(['measurement_unit_id']);
            $table->dropForeign(['ingredient_category_id']);
            $table->dropForeign(['preferred_supplier_id']);
            $table->dropColumn([
                'measurement_unit_id',
                'ingredient_category_id',
                'sku',
                'barcode',
                'maximum_stock',
                'reorder_point',
                'preferred_supplier_id',
                'storage_location',
                'is_track_inventory',
            ]);
            $table->string('unit')->default('g')->after('slug');
            $table->string('category')->nullable()->after('unit');
        });

        Schema::dropIfExists('suppliers');
        Schema::dropIfExists('ingredient_categories');
        Schema::dropIfExists('measurement_units');
    }
};
