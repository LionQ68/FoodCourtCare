<?php

return [
    /*
    |--------------------------------------------------------------------------
    | Loyalty & Rewards System Settings
    |--------------------------------------------------------------------------
    */

    // Default point earning ratio: e.g., 1 point per 20 THB spent
    // E.g., if earning_ratio is 20, then points = floor(order_amount / 20)
    'earning_ratio' => 20,

    // Expiry period for earned points in days (e.g., 365 days = 1 year)
    'expiry_days' => 365,

    // Bonus points rules values
    'birthday_bonus' => 50,

    'first_order_bonus' => 20,

    'daily_login_bonus' => 5,

    // Minimum points required to perform a redemption
    'minimum_redeem' => 10,
];
