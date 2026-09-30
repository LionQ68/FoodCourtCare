<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('health_profiles', function (Blueprint $table) {
            $table->string('sex_for_nutrition', 32)->nullable()->after('gender');
        });

        Schema::table('user_diseases', function (Blueprint $table) {
            $table->string('stage_system', 32)->nullable()->after('severity');
            $table->string('stage_code', 32)->nullable()->after('stage_system');
            $table->string('secondary_stage_code', 32)->nullable()->after('stage_code');
            $table->string('dialysis_status', 32)->nullable()->after('secondary_stage_code');
            $table->boolean('clinician_confirmed')->default(false)->after('dialysis_status');
            $table->json('clinical_metadata')->nullable()->after('clinician_confirmed');
            $table->timestamp('verified_at')->nullable()->after('clinical_metadata');
        });
    }

    public function down(): void
    {
        Schema::table('user_diseases', function (Blueprint $table) {
            $table->dropColumn([
                'stage_system',
                'stage_code',
                'secondary_stage_code',
                'dialysis_status',
                'clinician_confirmed',
                'clinical_metadata',
                'verified_at',
            ]);
        });

        Schema::table('health_profiles', function (Blueprint $table) {
            $table->dropColumn('sex_for_nutrition');
        });
    }
};
