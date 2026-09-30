<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class NotificationOutbox extends Model
{
    protected $table = 'notification_outbox';

    protected $guarded = ['id'];

    protected $casts = [
        'data' => 'array', 'available_at' => 'datetime',
        'delivered_at' => 'datetime', 'read_at' => 'datetime', 'attempts' => 'integer',
    ];
}
