<?php

return [
    'enabled' => env('ABA_PAYWAY_ENABLED', false),
    'merchant_id' => env('ABA_PAYWAY_MERCHANT_ID', ''),
    'api_key' => env('ABA_PAYWAY_API_KEY', ''),
    'api_url' => env('ABA_PAYWAY_API_URL', 'https://checkout-sandbox.payway.com.kh/api/payment-gateway/v1/payments/purchase'),
    'callback_url' => env('ABA_PAYWAY_CALLBACK_URL'),
    'ios_scheme' => env('ABA_PAYWAY_IOS_SCHEME', 'enrollment://payway-return'),
    'android_scheme' => env('ABA_PAYWAY_ANDROID_SCHEME', 'enrollment://payway-return'),
    'lifetime' => 15,
];
