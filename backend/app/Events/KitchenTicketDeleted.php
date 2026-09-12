<?php

namespace App\Events;

use Illuminate\Broadcasting\InteractsWithSockets;
use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcast;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

class KitchenTicketDeleted implements ShouldBroadcast
{
    use Dispatchable, InteractsWithSockets, SerializesModels;

    public function __construct(public int $ticketId, public int $vendorId) {}

    public function broadcastOn(): array
    {
        return [
            new PrivateChannel('admin.kitchen'),
            new PrivateChannel('kitchen.'.$this->vendorId),
            new PrivateChannel('vendor.'.$this->vendorId),
        ];
    }
}
