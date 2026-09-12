<?php

namespace App\Services\Payments;

interface PaymentProviderInterface
{
    /**
     * Create a payment intent on the gateway.
     */
    public function createIntent(float $amount, string $currency, array $metadata = []): array;

    /**
     * Verify payment status using reference token.
     */
    public function verify(string $reference): array;

    /**
     * Issue full or partial refund.
     */
    public function refund(string $reference, float $amount): array;
}
