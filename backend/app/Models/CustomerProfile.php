<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CustomerProfile extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'favorite_category_id',
        'birthday',
        'gender',
        'preferred_language',
        'preferred_payment_method',
        'preferred_meal_time',
        'average_order_value',
        'average_orders_per_month',
        'lifetime_spending',
        'lifetime_orders',
        'last_order_at',
        'customer_score',
        'loyalty_level',
        'favorite_cuisines',
        'favorite_vendors',
        'favorite_taste_tags',
        'segments',
        'healthy_preference',
        'spicy_preference',
        'vegetarian_preference',
    ];

    protected function casts(): array
    {
        return [
            'birthday' => 'date',
            'average_order_value' => 'decimal:2',
            'average_orders_per_month' => 'decimal:2',
            'lifetime_spending' => 'decimal:2',
            'lifetime_orders' => 'integer',
            'last_order_at' => 'datetime',
            'customer_score' => 'decimal:2',
            'favorite_cuisines' => 'array',
            'favorite_vendors' => 'array',
            'favorite_taste_tags' => 'array',
            'segments' => 'array',
            'healthy_preference' => 'boolean',
            'spicy_preference' => 'boolean',
            'vegetarian_preference' => 'boolean',
        ];
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
