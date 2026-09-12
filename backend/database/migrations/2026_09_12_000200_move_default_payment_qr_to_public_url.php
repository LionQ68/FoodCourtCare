<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::table('vendors')
            ->where(function ($query): void {
                $query->whereNull('payment_qr')
                    ->orWhere('payment_qr', 'assets/images/default_vendor_payment_qr.jpg');
            })
            ->update([
                'payment_qr' => 'public/payment-qr/default_vendor_payment_qr.jpg',
            ]);
    }

    public function down(): void
    {
        DB::table('vendors')
            ->where('payment_qr', 'public/payment-qr/default_vendor_payment_qr.jpg')
            ->update([
                'payment_qr' => 'assets/images/default_vendor_payment_qr.jpg',
            ]);
    }
};
