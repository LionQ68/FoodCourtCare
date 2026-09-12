<?php

namespace App\Services\Payments;

interface SlipVerificationProviderInterface
{
    /**
     * @return array<string, mixed>
     */
    public function verify(string $absoluteFilePath, float $expectedAmount): array;
}
