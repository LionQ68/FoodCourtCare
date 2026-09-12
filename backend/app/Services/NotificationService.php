<?php

namespace App\Services;

use App\Models\Order;
use App\Models\OrderNotification;

class NotificationService
{
    /**
     * Send order notification, log in database, and prepare for future provider hooks.
     */
    public function send(
        Order $order,
        string $title,
        string $body,
        string $channel = 'in_app',
        array $payload = []
    ): OrderNotification {
        return OrderNotification::create([
            'order_id' => $order->id,
            'user_id' => $order->user_id,
            'vendor_id' => $order->vendor_id,
            'channel' => $channel,
            'push' => $channel === 'push',
            'email' => $channel === 'email',
            'sms' => $channel === 'sms',
            'in_app' => $channel === 'in_app',
            'title' => $title,
            'body' => $body,
            'payload' => $payload,
            'status' => 'sent',
            'sent_at' => now(),
        ]);
    }
}
