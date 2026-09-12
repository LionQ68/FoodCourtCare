<?php

namespace App\Services\Payments;

use Illuminate\Support\Facades\Http;
use RuntimeException;

class EasySlipVerificationProvider implements SlipVerificationProviderInterface
{
    public function verify(string $absoluteFilePath, float $expectedAmount): array
    {
        $apiKey = (string) config('services.easyslip.api_key');
        if ($apiKey === '') {
            throw new RuntimeException('ยังไม่ได้ตั้งค่า EASYSLIP_API_KEY สำหรับตรวจสอบสลิป');
        }

        $file = fopen($absoluteFilePath, 'rb');
        if ($file === false) {
            throw new RuntimeException('ไม่สามารถอ่านไฟล์สลิปที่อัปโหลดได้');
        }

        try {
            $request = Http::withToken($apiKey)
                ->acceptJson()
                ->timeout((int) config('services.easyslip.timeout', 20))
                ->attach('image', $file, basename($absoluteFilePath));

            $response = $request->post(
                (string) config('services.easyslip.verify_url'),
                [
                    'matchAmount' => (string) round($expectedAmount, 2),
                    'checkDuplicate' => 'true',
                    'matchAccount' => 'true',
                ],
            );
        } finally {
            fclose($file);
        }

        if ($response->serverError() || in_array($response->status(), [401, 403, 429], true)) {
            throw new RuntimeException('ผู้ให้บริการตรวจสอบสลิปไม่พร้อมใช้งาน กรุณาลองใหม่อีกครั้ง');
        }

        $payload = $response->json();
        $payload = is_array($payload) ? $payload : [];
        $data = is_array($payload['data'] ?? null) ? $payload['data'] : [];
        $rawSlip = is_array($data['rawSlip'] ?? null) ? $data['rawSlip'] : [];
        $amountNode = is_array($rawSlip['amount'] ?? null) ? $rawSlip['amount'] : [];
        $amount = (float) ($data['amountInSlip'] ?? $amountNode['amount'] ?? 0);
        $transactionReference = trim((string) ($rawSlip['transRef'] ?? ''));
        $duplicate = (bool) ($data['isDuplicate'] ?? false);
        $amountMatched = array_key_exists('isAmountMatched', $data)
            ? (bool) $data['isAmountMatched']
            : abs($amount - $expectedAmount) < 0.01;
        $matchedAccount = $data['matchedAccount'] ?? null;
        $accountRequired = true;

        $verified = $response->successful()
            && ($payload['success'] ?? false) === true
            && array_key_exists('isDuplicate', $data)
            && $transactionReference !== ''
            && ! $duplicate
            && $amountMatched
            && (! $accountRequired || $matchedAccount !== null);

        $rejectionCode = null;
        $rejectionReason = null;
        if (! $response->successful() || ($payload['success'] ?? false) !== true) {
            $rejectionCode = (string) ($payload['error']['code'] ?? 'INVALID_SLIP');
            $rejectionReason = (string) ($payload['error']['message'] ?? 'ไม่พบข้อมูลธุรกรรมจากสลิป');
        } elseif ($duplicate) {
            $rejectionCode = 'DUPLICATE_SLIP';
            $rejectionReason = 'สลิปนี้เคยถูกใช้ยืนยันการชำระเงินแล้ว';
        } elseif (! $amountMatched) {
            $rejectionCode = 'AMOUNT_MISMATCH';
            $rejectionReason = 'ยอดเงินในสลิปไม่ตรงกับยอดที่ต้องชำระ';
        } elseif ($accountRequired && $matchedAccount === null) {
            $rejectionCode = 'RECEIVER_MISMATCH';
            $rejectionReason = 'บัญชีผู้รับในสลิปไม่ตรงกับบัญชีที่ลงทะเบียนไว้';
        } elseif ($transactionReference === '') {
            $rejectionCode = 'MISSING_TRANSACTION_REFERENCE';
            $rejectionReason = 'ไม่พบเลขอ้างอิงธุรกรรมในสลิป';
        }

        $sender = is_array($rawSlip['sender'] ?? null) ? $rawSlip['sender'] : [];
        $receiver = is_array($rawSlip['receiver'] ?? null) ? $rawSlip['receiver'] : [];

        return [
            'verified' => $verified,
            'transaction_reference' => $transactionReference !== '' ? $transactionReference : null,
            'amount' => $amount,
            'currency' => data_get($rawSlip, 'amount.local.currency'),
            'transferred_at' => $rawSlip['date'] ?? null,
            'sender_name' => data_get($sender, 'account.name.th') ?? data_get($sender, 'nameTh'),
            'receiver_name' => data_get($receiver, 'account.name.th') ?? data_get($receiver, 'nameTh'),
            // Use the full, provider-matched registered account, never masked OCR text.
            'receiver_account' => data_get($matchedAccount, 'bankNumber'),
            'receiver_bank_code' => data_get($matchedAccount, 'bank.code'),
            'rejection_code' => $rejectionCode,
            'rejection_reason' => $rejectionReason,
            'payload' => $payload,
        ];
    }
}
