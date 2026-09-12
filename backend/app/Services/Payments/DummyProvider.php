<?php

namespace App\Services\Payments;

class DummyProvider implements PaymentProviderInterface
{
    /**
     * Create a payment intent on the gateway.
     */
    public function createIntent(float $amount, string $currency, array $metadata = []): array
    {
        return [
            'success' => true,
            'provider' => 'dummy',
            'provider_reference' => 'dummy_ref_'.uniqid(),
            'amount' => $amount,
            'currency' => $currency,
            'status' => 'pending',
            'metadata' => $metadata,
        ];
    }

    /**
     * Verify payment status using reference token.
     */
    public function verify(string $reference): array
    {
        return [
            'success' => true,
            'status' => 'paid', // Autoconfirms as paid immediately for dummy flow
            'provider_reference' => $reference,
        ];
    }

    /**
     * Issue full or partial refund.
     */
    public function refund(string $reference, float $amount): array
    {
        return [
            'success' => true,
            'status' => 'refunded',
            'provider_reference' => $reference,
            'refunded_amount' => $amount,
        ];
    }
}
