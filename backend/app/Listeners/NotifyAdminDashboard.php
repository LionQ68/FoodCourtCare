<?php

namespace App\Listeners;

use App\Services\KitchenRealtimeService;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Queue\InteractsWithQueue;

class NotifyAdminDashboard implements ShouldQueue
{
    use InteractsWithQueue;

    public function __construct(private KitchenRealtimeService $realtimeService) {}

    public function handle(object $event): void
    {
        $this->realtimeService->broadcastDashboard();
    }
}
