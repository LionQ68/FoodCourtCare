<?php

namespace Tests\Unit;

use App\Services\Payments\OcrSlipParser;
use PHPUnit\Framework\TestCase;

class OcrSlipParserTest extends TestCase
{
    public function test_thai_date_masked_receiver_and_incomplete_images(): void
    {
        $parser = new OcrSlipParser;
        $text = "12 ก.ย. 2569 12:30\nผู้รับเงิน: ทดสอบ ระบบ\nธนาคารกสิกรไทย\nxxx-x-xx7890\nจำนวนเงิน: 80.00 บาท\nเลขอ้างอิง: TEST123456";
        $result = $parser->parse($text, 95);
        $this->assertTrue($result['verified']);
        $this->assertFalse($result['bank_verified']);
        $this->assertStringStartsWith('2026-09-12T12:30:', $result['transferred_at']);
        $this->assertTrue(OcrSlipParser::accountMatches($result['receiver_account'], '1234567890'));
        $this->assertFalse(OcrSlipParser::accountMatches($result['receiver_account'], '1234567899'));
        $this->assertFalse($parser->parse($text, 20)['verified']);
        $this->assertFalse($parser->parse('THAI QR PAYMENT PromptPay 80.00', 95)['verified']);
        $this->assertFalse($parser->parse(str_replace('ผู้รับเงิน:', 'ผู้โอน:', $text), 95)['verified']);
    }
}
