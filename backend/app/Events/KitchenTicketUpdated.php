<?php

namespace App\Events;

use App\Models\KitchenTicket;
use Illuminate\Broadcasting\InteractsWithSockets;
use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcast;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

class KitchenTicketUpdated implements ShouldBroadcast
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

    public function broadcastAs(): string
    {
        return match ($this->ticket->status) {
            'accepted' => 'KitchenTicketAccepted',
            'cooking' => 'KitchenTicketCooking',
            'ready' => 'KitchenTicketReady',
            'served' => 'KitchenTicketServed',
            'cancelled' => 'KitchenTicketCancelled',
            default => 'KitchenTicketUpdated',
        };
    }
}
