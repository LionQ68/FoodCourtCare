<?php

namespace App\Services;

use GuzzleHttp\Client;
use Minishlink\WebPush\Subscription;
use Minishlink\WebPush\WebPush;
use Psr\Http\Client\ClientInterface;

class WebPushTransport
{
    public function __construct(private ?ClientInterface $client = null) {}

    public function send(array $subscription, string $payload): string
    {
        $push = new WebPush(['VAPID' => ['subject' => config('webpush.subject'), 'publicKey' => config('webpush.public_key'), 'privateKey' => config('webpush.private_key')]], ['TTL' => 300], $this->client ?? new Client(['timeout' => 10, 'allow_redirects' => false]));
        $report = $push->sendOneNotification(Subscription::create($subscription), $payload);

        return $report->isSubscriptionExpired() ? 'expired' : ($report->isSuccess() ? 'sent' : 'retry');
    }
}
