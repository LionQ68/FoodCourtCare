<?php

namespace App\Services\Payments;

use Symfony\Component\Process\Process;

class LocalSlipOcr
{
    public function read(string $path): array
    {
        $size = @getimagesize($path);
        if (! $size || $size[0] * $size[1] > 16000000) {
            throw new \RuntimeException('รูปสลิปไม่ถูกต้องหรือมีขนาดภาพใหญ่เกินไป');
        }
        $process = new Process([
            config('services.slip_verification.node_binary', 'node'),
            base_path('ocr/recognize.mjs'), $path,
        ], base_path('ocr'), null, null, config('services.slip_verification.ocr_timeout', 60));
        $process->mustRun();
        $result = json_decode($process->getOutput(), true, 512, JSON_THROW_ON_ERROR);
        return ['text' => (string) ($result['text'] ?? ''), 'confidence' => (float) ($result['confidence'] ?? 0)];
    }
}
