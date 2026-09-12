<?php

namespace App\Services\Payments;

use App\Models\Payment;
use Carbon\CarbonImmutable;
use Throwable;

class SlipPaymentValidator
{
    /** Fail closed: provider success alone is not payment authorization. */
    public function validate(Payment $payment, array $result): array
    {
        if (($result['verified'] ?? false) !== true) {
            return $this->reject($result, $result['rejection_code'] ?? 'INVALID_SLIP', $result['rejection_reason'] ?? 'ไม่พบธุรกรรมธนาคารที่ตรวจสอบได้');
        }
        $receiver = $payment->raw_payload['receiver'] ?? [];
        if (empty($result['transaction_reference']) || strlen($result['transaction_reference']) > 255) {
            return $this->reject($result, 'MISSING_REFERENCE', 'ไม่พบเลขอ้างอิงธุรกรรมที่ถูกต้อง');
        }
        if (! is_numeric($result['amount'] ?? null)
            || round((float) $result['amount'] * 100) !== round((float) $payment->amount * 100)) {
            return $this->reject($result, 'AMOUNT_MISMATCH', 'ยอดเงินในสลิปไม่ตรงกับยอดที่ต้องชำระ');
        }
        if (($result['currency'] ?? null) !== 'THB' || $payment->currency !== 'THB') {
            return $this->reject($result, 'CURRENCY_MISMATCH', 'ต้องเป็นรายการโอนสกุลเงินบาท (THB) เท่านั้น');
        }
        $account = preg_replace('/[ -]/', '', (string) ($result['receiver_account'] ?? ''));
        $ocr = $payment->provider === 'image_ocr';
        $accountMatches = $ocr
            ? OcrSlipParser::accountMatches($account, $receiver['account_number'] ?? '')
            : ctype_digit($account) && $account === ($receiver['account_number'] ?? '');
        if (empty($receiver['account_number']) || ! $accountMatches
            || (string) ($result['receiver_bank_code'] ?? '') !== (string) ($receiver['bank_code'] ?? '')) {
            return $this->reject($result, 'RECEIVER_MISMATCH', 'บัญชีผู้รับไม่ตรงกับบัญชีที่แสดงในรายการชำระเงิน');
        }
        if ($ocr && (! filled($receiver['account_name'] ?? null)
            || ! str_contains(OcrSlipParser::normalizedName($result['receiver_text'] ?? ''), OcrSlipParser::normalizedName($receiver['account_name'])))) {
            return $this->reject($result, 'RECEIVER_NAME_MISMATCH', 'อ่านชื่อผู้รับไม่ตรงกับบัญชีที่ร้านตั้งไว้ กรุณาแนบสลิปที่ชัดเจน');
        }
        try {
            $date = $result['transferred_at'] ?? null;
            if (! is_string($date) || ! preg_match('/^\d{4}-\d{2}-\d{2}T/', $date)) {
                throw new \InvalidArgumentException('Missing transfer date');
            }
            $transferredAt = CarbonImmutable::parse($date);
            $earliest = $ocr ? $payment->created_at->copy()->startOfMinute() : $payment->created_at->copy()->startOfSecond();
            if ($transferredAt->lt($earliest) || $transferredAt->gt(now())) {
                return $this->reject($result, 'TRANSFER_TIME_MISMATCH', 'เวลาการโอนต้องไม่ก่อนสร้างรายการชำระเงินและไม่เป็นเวลาในอนาคต');
            }
        } catch (Throwable) {
            return $this->reject($result, 'INVALID_TRANSFER_TIME', 'ไม่พบเวลาการโอนที่ตรวจสอบได้');
        }

        return $result;
    }

    private function reject(array $result, string $code, string $message): array
    {
        return array_merge($result, ['verified' => false, 'rejection_code' => $code, 'rejection_reason' => $message]);
    }
}
