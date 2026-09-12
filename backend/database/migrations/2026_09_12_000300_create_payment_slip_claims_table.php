<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('payment_slip_claims', function (Blueprint $table) {
            $table->id();
            $table->foreignId('payment_id')->constrained()->restrictOnDelete();
            $table->foreignId('attempt_id')->nullable()->constrained('payment_verification_attempts')->nullOnDelete();
            $table->string('reference_hash', 64)->unique();
            $table->string('file_hash', 64)->unique();
            $table->timestamps();
        });

        // Reserve historical evidence too; do not alter historical payment states.
        DB::table('payment_verification_attempts')->where('status', 'verified')
            ->whereNotNull('transaction_reference')->orderBy('id')->chunkById(100, function ($attempts) {
                foreach ($attempts as $attempt) {
                    DB::table('payment_slip_claims')->insertOrIgnore([
                        'payment_id' => $attempt->payment_id,
                        'attempt_id' => $attempt->id,
                        'reference_hash' => hash('sha256', trim($attempt->transaction_reference)),
                        'file_hash' => $attempt->file_hash,
                        'created_at' => now(), 'updated_at' => now(),
                    ]);
                }
            });
    }

    public function down(): void
    {
        Schema::dropIfExists('payment_slip_claims');
    }
};
