<?php

declare(strict_types=1);

/*
|--------------------------------------------------------------------------
| Profi TJ — единый доменный конфиг (владелец: агент A / core)
|--------------------------------------------------------------------------
| Wave-2 агенты НЕ правят этот файл: нужные изменения — в отчёт интегратору.
| Все секреты приходят из env (.env.example — прод-ориентированный шаблон).
*/

return [

    'otp' => [
        'ttl' => (int) env('OTP_TTL', 300),
        'resend_seconds' => (int) env('OTP_RESEND_SECONDS', 60),
        'daily_limit' => (int) env('OTP_DAILY_LIMIT', 5),
        // В local/testing код фиксированный — для тестов и ревьюеров сторов.
        'fixed_code' => env('OTP_FIXED_CODE', '1111'),
        'telegram_gateway' => [
            'token' => env('TELEGRAM_GATEWAY_TOKEN'),
            'chat_id' => env('TELEGRAM_GATEWAY_CHAT_ID'),
        ],
        'osonsms' => [
            'login' => env('OSONSMS_LOGIN'),
            'password' => env('OSONSMS_PASSWORD'),
            'sender' => env('OSONSMS_SENDER', 'ProfiTJ'),
        ],
    ],

    'billing' => [
        'welcome_bonus_tjs' => '100.00',
        'bid_refund_after_hours' => 48,
        'min_topup_tjs' => '10.00',
        'pending_invoice_after_hours' => 24,
    ],

    'payments' => [
        // Допустимое расхождение времени вебхука (сек) для защиты от replay.
        'webhook_tolerance_seconds' => (int) env('PAYMENTS_WEBHOOK_TOLERANCE', 300),
        'providers' => [
            'smartpay' => [
                'merchant_id' => env('SMARTPAY_MERCHANT_ID'),
                'secret' => env('SMARTPAY_SECRET'),
                'base_url' => env('SMARTPAY_BASE_URL', 'https://smartpay.tj'),
            ],
            'alif' => [
                'merchant_id' => env('ALIF_MERCHANT_ID'),
                'secret' => env('ALIF_SECRET'),
                'base_url' => env('ALIF_BASE_URL', 'https://alif.tj'),
            ],
            'dcnext' => [
                'merchant_id' => env('DCNEXT_MERCHANT_ID'),
                'secret' => env('DCNEXT_SECRET'),
                'base_url' => env('DCNEXT_BASE_URL', 'https://dcnext-ecom.dc.tj'),
            ],
            'eskhata' => [
                'merchant_id' => env('ESKHATA_MERCHANT_ID'),
                'secret' => env('ESKHATA_SECRET'),
                'base_url' => env('ESKHATA_BASE_URL', 'https://www.eskhata.com'),
            ],
        ],
    ],

    'push' => [
        'driver' => env('PUSH_DRIVER', 'log'), // log | fcm
        'fcm' => [
            'project_id' => env('FCM_PROJECT_ID'),
            'credentials' => env('FCM_CREDENTIALS'), // путь к service-account json
        ],
    ],

    'geo' => [
        'default_radius_km' => (int) env('GEO_DEFAULT_RADIUS_KM', 15),
    ],

];
