<?php

namespace App\Events;

use App\Models\KitchenTicket;
use Illuminate\Broadcasting\InteractsWithSockets;
use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcast;
use Illuminate\Contracts\Events\ShouldDispatchAfterCommit;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

class KitchenTicketCreated implements ShouldBroadcast, ShouldDispatchAfterCommit
{
    use Dispatchable, InteractsWithSockets, SerializesModels;

    public function __construct(public KitchenTicket $ticket) {}

    public function broadcastOn(): array
    {
        return [
            new PrivateChannel('admin.kitchen'),
            new PrivateChannel('kitchen.'.$this->ticket->vendor_id),
            new PrivateChannel('vendor.'.$this->ticket->vendor_id),
        ];
    }
}
