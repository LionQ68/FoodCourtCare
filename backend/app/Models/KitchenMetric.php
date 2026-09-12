<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class KitchenMetric extends Model
{
    use HasFactory;

    protected $table = 'kitchen_metrics';

    protected $fillable = [
        'vendor_id',
        'date',
        'orders_count',
        'served_count',
        'cancelled_count',
        'average_wait_time',
        'average_cook_time',
        'average_queue_time',
        'peak_hour',
    ];

    protected $casts = [
        'date' => 'date',
        'average_wait_time' => 'float',
        'average_cook_time' => 'float',
        'average_queue_time' => 'float',
    ];

    public function vendor()
    {
        return $this->belongsTo(Vendor::class);
    }
}
