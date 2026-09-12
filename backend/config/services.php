<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Mailgun, Postmark, AWS and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'postmark' => [
        'token' => env('POSTMARK_TOKEN'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    'resend' => [
        'key' => env('RESEND_KEY'),
    ],

    'easyslip' => [
        'api_key' => env('EASYSLIP_API_KEY'),
        'verify_url' => env('EASYSLIP_VERIFY_URL', 'https://api.easyslip.com/v2/verify/bank'),
        'timeout' => env('EASYSLIP_TIMEOUT', 20),
    ],

    'slip_verification' => [
        'driver' => 'easyslip',
        'mode' => env('PAYMENT_VERIFICATION_MODE', 'bank_api'),
        'node_binary' => env('OCR_NODE_BINARY', 'node'),
        'ocr_timeout' => 60,
    ],

    'transfer' => [
        'account_name' => env('TRANSFER_ACCOUNT_NAME', ''),
        'account_number' => env('TRANSFER_ACCOUNT_NUMBER', ''),
        'bank_code' => env('TRANSFER_BANK_CODE', ''),
        'qr_path' => env('TRANSFER_QR_PATH', 'public/payment-qr/default_vendor_payment_qr.jpg'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

];
