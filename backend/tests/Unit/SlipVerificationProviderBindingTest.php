<?php

namespace Tests\Unit;

use App\Services\Payments\EasySlipVerificationProvider;
use App\Services\Payments\SlipVerificationProviderInterface;
use Tests\TestCase;

class SlipVerificationProviderBindingTest extends TestCase
{
    public function test_local_configuration_cannot_enable_image_only_payment_confirmation(): void
    {
        config(['services.slip_verification.driver' => 'local']);
        $this->assertInstanceOf(EasySlipVerificationProvider::class, app(SlipVerificationProviderInterface::class));
    }
}
