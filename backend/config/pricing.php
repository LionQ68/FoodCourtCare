<?php

return [
    /*
    |--------------------------------------------------------------------------
    | Service Charge Options
    |--------------------------------------------------------------------------
    |
    | Define service charge percentages, minimum threshold fees, and maximum caps.
    |
    */
    'service_charge_percent' => 0.0,
    'minimum_service_charge' => 0.0,
    'maximum_service_charge' => 0.0,

    /*
    |--------------------------------------------------------------------------
    | Value Added Tax (VAT) Options
    |--------------------------------------------------------------------------
    |
    | Define VAT percentage and calculation method.
    | vat_type can be 'exclusive' (tax added to total) or 'inclusive' (tax built-in).
    |
    */
    'vat_percent' => 0.0,
    'vat_type' => 'exclusive', // 'exclusive' or 'inclusive'

    /*
    |--------------------------------------------------------------------------
    | General Options
    |--------------------------------------------------------------------------
    |
    | Global pricing attributes like currency symbols and rounding decimals.
    |
    */
    'currency' => 'THB',
    'rounding_precision' => 2,
];
