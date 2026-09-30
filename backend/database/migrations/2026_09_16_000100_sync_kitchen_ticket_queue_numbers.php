<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::table('kitchen_tickets')
            ->join('queues', 'queues.order_id', '=', 'kitchen_tickets.order_id')
            ->select('kitchen_tickets.id', 'queues.queue_number')
            ->orderBy('kitchen_tickets.id')
            ->get()
            ->each(function ($ticket) {
                DB::table('kitchen_tickets')
                    ->where('id', $ticket->id)
                    ->update(['queue_number' => (string) $ticket->queue_number]);
            });
    }

    public function down(): void
    {
        // This migration repairs duplicated display data from the canonical queue.
    }
};
