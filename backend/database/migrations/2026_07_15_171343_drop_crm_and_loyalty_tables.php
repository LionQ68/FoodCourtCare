<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::dropIfExists('reward_redemptions');
        Schema::dropIfExists('reward_transactions');
        Schema::dropIfExists('reward_rules');
        Schema::dropIfExists('reward_points');
        Schema::dropIfExists('customer_activities');
        Schema::dropIfExists('customer_profiles');
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        // No rollbacks needed as CRM/Loyalty is permanently removed.
    }
};
