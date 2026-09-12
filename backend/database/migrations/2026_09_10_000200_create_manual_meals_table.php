<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('manual_meals', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->unsignedBigInteger('menu_id')->nullable();
            $table->string('name');
            $table->text('image_url')->nullable();
            $table->date('eaten_on');
            $table->string('meal_type', 20);
            $table->decimal('quantity', 6, 2);
            $table->text('note')->nullable();
            $table->json('nutrition_snapshot');
            $table->uuid('request_key');
            $table->timestamps();
            $table->unique(['user_id', 'request_key']);
            $table->index(['user_id', 'eaten_on']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('manual_meals');
    }
};
