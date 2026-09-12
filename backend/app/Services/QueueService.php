<?php

namespace App\Services;

use App\Models\Queue;

class QueueService
{
    public function changeStatus(Queue $queue, string $status, ?string $note, ?int $userId): Queue
    {
        $from = $queue->status;
        $queue->update([
            'status' => $status,
            'called_at' => $status === 'called' ? now() : $queue->called_at,
            'served_at' => $status === 'served' ? now() : $queue->served_at,
        ]);
        $queue->logs()->create(['changed_by' => $userId, 'from_status' => $from, 'to_status' => $status, 'note' => $note]);

        return $queue->refresh()->load('logs');
    }
}
