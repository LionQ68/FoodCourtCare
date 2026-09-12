<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('vendor_menu_option_groups', function (Blueprint $table) {
            $table->id();
            $table->foreignId('vendor_menu_id')->constrained('vendor_menus')->cascadeOnDelete();
            $table->string('name');
            $table->string('selection_type')->default('single'); // single, multiple
            $table->integer('minimum')->default(0);
            $table->integer('maximum')->default(1);
            $table->integer('sort_order')->default(0);
            $table->timestamps();
        });

        Schema::create('vendor_menu_options', function (Blueprint $table) {
            $table->id();
            $table->foreignId('option_group_id')->constrained('vendor_menu_option_groups')->cascadeOnDelete();
            $table->string('name');
            $table->decimal('price_adjustment', 8, 2)->default(0.00);
            $table->boolean('is_default')->default(false);
            $table->integer('sort_order')->default(0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('vendor_menu_options');
        Schema::dropIfExists('vendor_menu_option_groups');
    }
};
