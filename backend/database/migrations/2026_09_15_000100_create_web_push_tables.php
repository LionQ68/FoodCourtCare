<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('web_push_subscriptions', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->unsignedBigInteger('token_id');
            $t->string('endpoint_hash', 64)->unique();
            $t->text('subscription');
            $t->unsignedBigInteger('start_id')->default(0);
            $t->timestamps();
        });
        Schema::create('web_push_deliveries', function (Blueprint $t) {
            $t->id();
            $t->foreignId('subscription_id')->constrained('web_push_subscriptions')->cascadeOnDelete();
            $t->foreignId('notification_id')->constrained('notifications')->cascadeOnDelete();
            $t->string('status')->default('pending');
            $t->unsignedInteger('attempts')->default(0);
            $t->timestamp('available_at')->useCurrent();
            $t->timestamps();
            $t->unique(['subscription_id', 'notification_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('web_push_deliveries');
        Schema::dropIfExists('web_push_subscriptions');
    }
};
