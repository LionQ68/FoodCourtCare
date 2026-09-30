<?php

namespace App\Console\Commands;

use App\Models\NotificationOutbox;
use App\Models\OrderNotification;
use App\Services\NotificationService;
use Illuminate\Console\Command;

class DeliverNotifications extends Command
{
    protected $signature = 'notifications:deliver {--import-legacy : Import existing in-app order notifications} {--retry-failed : Requeue exhausted deliveries}';

    protected $description = 'Deliver committed notification events to the central inbox';

    public function handle(NotificationService $service): int
    {
        if ($this->option('import-legacy')) {
            OrderNotification::where('channel', 'in_app')->whereNotNull('user_id')
                ->whereNotExists(function ($query) {
                    $query->selectRaw('1')->from('notification_outbox')
                        ->whereColumn('notification_outbox.order_notification_id', 'order_notifications.id');
                })->chunkById(100, function ($rows) {
                    foreach ($rows as $row) {
                        NotificationOutbox::firstOrCreate([
                            'user_id' => $row->user_id,
                            'event_key' => hash('sha256', "legacy-order-notification:{$row->id}"),
                        ], [
                            'type' => 'order.status_changed', 'title' => $row->title,
                            'message' => $row->body, 'data' => array_merge($row->payload ?? [], [
                                'order_id' => $row->order_id, 'vendor_id' => $row->vendor_id,
                            ]),
                            'order_notification_id' => $row->id, 'read_at' => $row->read_at,
                            'available_at' => now(), 'created_at' => $row->created_at,
                        ]);
                    }
                });
        }
        if ($this->option('retry-failed')) {
            NotificationOutbox::where('status', 'failed')->where('attempts', '>=', 5)
                ->update(['attempts' => 0, 'available_at' => now()]);
        }
        $failed = 0;
        NotificationOutbox::whereIn('status', ['pending', 'failed'])
            ->where('attempts', '<', 5)->where('available_at', '<=', now())
            ->chunkById(100, function ($events) use ($service, &$failed) {
                foreach ($events as $event) {
                    if (! $service->deliver($event->id)) {
                        $failed++;
                    }
                }
            });
        $this->info("Notification processing complete; unsuccessful attempts: {$failed}");

        return $failed ? self::FAILURE : self::SUCCESS;
    }
}
