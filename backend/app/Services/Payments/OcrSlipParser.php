<?php

namespace App\Services\Payments;

use Carbon\CarbonImmutable;

class OcrSlipParser
{
    public function parse(string $text, float $confidence): array
    {
        $text = strtr($text, array_combine(preg_split('//u', '๐๑๒๓๔๕๖๗๘๙', -1, PREG_SPLIT_NO_EMPTY), str_split('0123456789')));
        $text = str_replace(["\r", "\u{00a0}"], ['', ' '], $text);
        $result = ['verified' => false, 'bank_verified' => false, 'verification_method' => 'image_ocr', 'payload' => ['method' => 'image_ocr', 'bank_verified' => false, 'confidence' => $confidence], 'rejection_code' => 'OCR_INCOMPLETE', 'rejection_reason' => 'อ่านข้อมูลสำคัญในสลิปไม่ครบ กรุณาใช้สลิปต้นฉบับที่ชัดเจน'];
        if ($confidence < 45) return $result;

        // Labels delimit fields: do not pick arbitrary numbers or sender-account details.
        preg_match('/(?:จำนวนเงิน|ยอดโอน|ยอดเงิน|Amount)\s*:?\s*(?:THB\s*)?([0-9,]+\.\d{2})\s*(บาท|THB)?/iu', $text, $amount);
        preg_match('/(?:เลขที่รายการ|เลขอ้างอิง|รหัสอ้างอิง|หมายเลขรายการ|Transaction\s*(?:ID|Ref)|Reference)\s*:?\s*([A-Z0-9][A-Z0-9-]{5,79})/iu', $text, $reference);
        preg_match('/(?:^|\n)\s*(?:ผู้รับเงิน|ผู้รับ|โอนไปยัง|ไปยัง|ถึง|Recipient|Beneficiary|To)\s*:?\s*(.+)/isu', $text, $receiver);
        $block = preg_split('/\n\s*(?:จำนวนเงิน|ยอดโอน|ยอดเงิน|Amount|เลขที่รายการ|เลขอ้างอิง|รหัสอ้างอิง|Reference|Transaction|ผู้โอน|From)/iu', $receiver[1] ?? '')[0] ?? '';
        $account = null;
        preg_match_all('/[0-9xX*•](?:[0-9xX*• -]{4,28})[0-9xX*•]/u', $block, $accounts);
        foreach ($accounts[0] as $candidate) {
            $candidate = preg_replace('/[ -]/', '', $candidate);
            if (strlen($candidate) >= 6 && preg_match_all('/\d/', $candidate) >= 4) {
                $account = $candidate;
                break;
            }
        }
        $bankCode = null;
        foreach (['004' => 'กสิกร|KASIKORN|KBANK|K PLUS', '014' => 'ไทยพาณิชย์|SCB|SIAM COMMERCIAL', '002' => 'กรุงเทพ|BANGKOK BANK|BBL', '006' => 'กรุงไทย|KRUNG THAI|KRUNGTHAI|KTB', '025' => 'กรุงศรี|KRUNGSRI|AYUDHYA', '011' => 'ทหารไทยธนชาต|TTB', '030' => 'ออมสิน|GSB|GOVERNMENT SAVINGS', '034' => 'ธ\.ก\.ส\.|BAAC', '069' => 'เกียรตินาคิน|KKP', '022' => 'ซีไอเอ็มบี|CIMB', '024' => 'ยูโอบี|UOB'] as $code => $names) {
            if (preg_match('/(?:'.$names.')/iu', $block)) { $bankCode = (string) $code; break; }
        }
        $date = $this->date($text);
        if (! isset($amount[1], $reference[1]) || ! $account || ! $bankCode || ! $date || trim($block) === '') return $result;
        $currency = ! empty($amount[2]) || preg_match('/\bTHB\b|บาท/u', $text) ? 'THB' : null;
        return array_merge($result, [
            'verified' => true, 'amount' => (float) str_replace(',', '', $amount[1]), 'currency' => $currency,
            'transaction_reference' => strtoupper($reference[1]), 'transferred_at' => $date->toIso8601String(),
            'receiver_name' => mb_substr(trim($block), 0, 255), 'receiver_account' => $account,
            'receiver_bank_code' => $bankCode, 'receiver_text' => $block,
            'rejection_code' => null, 'rejection_reason' => null,
        ]);
    }

    public static function normalizedName(string $name): string
    {
        return mb_strtolower(preg_replace('/[\s\p{P}]+/u', '', $name));
    }

    public static function accountMatches(string $actual, string $expected): bool
    {
        $actual = preg_replace('/[ -]/', '', $actual);
        $chars = preg_split('//u', $actual, -1, PREG_SPLIT_NO_EMPTY);
        if (count($chars) !== strlen($expected) || preg_match_all('/\d/', $actual) < 4) return false;
        foreach ($chars as $i => $char) {
            if (! in_array($char, ['x', 'X', '*', '•'], true) && $char !== $expected[$i]) return false;
        }
        return true;
    }

    private function date(string $text): ?CarbonImmutable
    {
        $months = ['ม.ค.' => '01', 'ก.พ.' => '02', 'มี.ค.' => '03', 'เม.ย.' => '04', 'พ.ค.' => '05', 'มิ.ย.' => '06', 'ก.ค.' => '07', 'ส.ค.' => '08', 'ก.ย.' => '09', 'ต.ค.' => '10', 'พ.ย.' => '11', 'ธ.ค.' => '12'];
        $text = strtr($text, $months);
        if (! preg_match('/\b(\d{1,2})[\/ -](\d{1,2})[\/ -](\d{4}|\d{2})(?!\d)[\s\S]{0,35}?(\d{2}):(\d{2})(?::(\d{2}))?/', $text, $m)) return null;
        $year = (int) $m[3];
        if ($year < 100) $year += $year >= 40 ? 2500 : 2000;
        if ($year > 2400) $year -= 543;
        try {
            return CarbonImmutable::createSafe($year, (int) $m[2], (int) $m[1], (int) $m[4], (int) $m[5], (int) ($m[6] ?? 0), 'Asia/Bangkok');
        } catch (\Throwable) { return null; }
    }
}
