<?php

namespace App\Services\Payments;

use Illuminate\Validation\ValidationException;

class TransferReceiver
{
    public static function configured(): bool
    {
        return filled(config('services.easyslip.api_key'))
            && filled(config('services.transfer.account_name'))
            && preg_match('/^[0-9 -]{6,30}$/', (string) config('services.transfer.account_number')) === 1
            && preg_match('/^\d{3}$/', (string) config('services.transfer.bank_code')) === 1
            && filled(config('services.transfer.qr_path'));
    }

    public static function snapshot(): array
    {
        if (! self::configured()) {
            throw ValidationException::withMessages([
                'payment' => ['ระบบยังไม่พร้อมรับโอน กรุณาให้ผู้ดูแลตั้งค่า EasySlip และบัญชีรับเงินกลาง FoodCourtCare ก่อนโอนเงิน'],
            ]);
        }

        return [
            'name' => 'FoodCourtCare',
            'account_name' => config('services.transfer.account_name'),
            'account_number' => preg_replace('/\D/', '', config('services.transfer.account_number')),
            'bank_code' => config('services.transfer.bank_code'),
            'qr_path' => config('services.transfer.qr_path'),
        ];
    }
}
