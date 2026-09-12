<?php

namespace App\Services\Payments;

use App\Models\Vendor;
use Illuminate\Validation\ValidationException;

class VendorTransferReceiver
{
    public static function snapshot(Vendor $vendor): array
    {
        if (! filled($vendor->payment_account_name)
            || ! preg_match('/^\d{6,20}$/', preg_replace('/[ -]/', '', (string) $vendor->payment_account_number))
            || ! preg_match('/^\d{3}$/', (string) $vendor->payment_bank_code)
            || ! filled($vendor->payment_qr)) {
            throw ValidationException::withMessages(['payment' => ['ร้าน '.$vendor->name.' ยังตั้งค่า QR และข้อมูลบัญชีรับเงินไม่ครบ กรุณาติดต่อร้านก่อนโอน']]);
        }
        return [
            'name' => $vendor->name,
            'account_name' => $vendor->payment_account_name,
            'account_number' => preg_replace('/\D/', '', $vendor->payment_account_number),
            'bank_code' => $vendor->payment_bank_code,
            'qr_path' => $vendor->payment_qr,
        ];
    }
}
