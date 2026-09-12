<?php

namespace App\Listeners;

use App\Events\KitchenTicketDeleted;
use App\Services\KitchenRealtimeService;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Queue\InteractsWithQueue;

class UpdateEstimatedWaitingTime implements ShouldQueue
{
    use InteractsWithQueue;

    public function __construct(private KitchenRealtimeService $realtimeService) {}

    public function handle(object $event): void
    {
        $vendorId = null;

        if ($event instanceof KitchenTicketDeleted) {
            $vendorId = $event->vendorId;
        } elseif (isset($event->ticket)) {
            $vendorId = $event->ticket->vendor_id;
        }

        if ($vendorId) {
            $this->realtimeService->recalculateWaitingTime($vendorId);
        }
    }
}
