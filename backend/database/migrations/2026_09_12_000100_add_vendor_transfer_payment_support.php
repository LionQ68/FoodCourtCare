<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('vendors', function (Blueprint $table) {
            $table->string('payment_qr')
                ->default('public/payment-qr/default_vendor_payment_qr.jpg')
                ->after('cover_image');
        });

        Schema::table('payments', function (Blueprint $table) {
            $table->foreignId('vendor_id')->nullable()->after('checkout_session_id')
                ->constrained()->nullOnDelete();
            $table->index(['checkout_session_id', 'vendor_id']);
        });

        Schema::table('orders', function (Blueprint $table) {
            $table->foreignId('payment_id')->nullable()->after('vendor_id')
                ->constrained()->nullOnDelete();
        });

        Schema::create('payment_verification_attempts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('payment_id')->constrained()->cascadeOnDelete();
            $table->foreignId('uploaded_by')->nullable()->constrained('users')->nullOnDelete();
            $table->string('slip_path');
            $table->string('original_name')->nullable();
            $table->string('mime_type', 100)->nullable();
            $table->unsignedBigInteger('file_size')->nullable();
            $table->string('file_hash', 64)->index();
            $table->string('provider', 50)->nullable();
            $table->string('status', 30)->default('processing')->index();
            $table->string('transaction_reference')->nullable()->index();
            $table->decimal('detected_amount', 10, 2)->nullable();
            $table->timestamp('transferred_at')->nullable();
            $table->string('sender_name')->nullable();
            $table->string('receiver_name')->nullable();
            $table->string('receiver_account')->nullable();
            $table->string('rejection_code', 80)->nullable();
            $table->text('rejection_reason')->nullable();
            $table->json('provider_payload')->nullable();
            $table->timestamp('verified_at')->nullable();
            $table->timestamps();
        });

        DB::table('vendors')->whereNull('payment_qr')->update([
            'payment_qr' => 'public/payment-qr/default_vendor_payment_qr.jpg',
        ]);

        DB::table('payments')
            ->whereNotNull('order_id')
            ->orderBy('id')
            ->eachById(function ($payment): void {
                $order = DB::table('orders')->where('id', $payment->order_id)->first();
                if ($order === null) {
                    return;
                }

                DB::table('payments')->where('id', $payment->id)->update([
                    'vendor_id' => $order->vendor_id,
                ]);
                DB::table('orders')->where('id', $order->id)->update([
                    'payment_id' => $payment->id,
                ]);
            });
    }

    public function down(): void
    {
        Schema::dropIfExists('payment_verification_attempts');

        Schema::table('orders', function (Blueprint $table) {
            $table->dropConstrainedForeignId('payment_id');
        });

        Schema::table('payments', function (Blueprint $table) {
            $table->dropIndex(['checkout_session_id', 'vendor_id']);
            $table->dropConstrainedForeignId('vendor_id');
        });

        Schema::table('vendors', function (Blueprint $table) {
            $table->dropColumn('payment_qr');
        });
    }
};
