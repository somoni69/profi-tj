<?php

declare(strict_types=1);

// CORS (аудит L6): без конфига Laravel отдавал Access-Control-Allow-Origin: *
// для любого origin. API публичный (Guest Mode), credentials не используются —
// разрешаем только лендинг и мобильное приложение (без Origin).
return [
    'paths' => ['api/*'],
    'allowed_methods' => ['*'],
    'allowed_origins' => array_values(array_filter([
        env('WEB_LANDING_URL', 'https://profi.tj'),
        env('WEB_LANDING_URL_LOCAL', 'http://localhost:3000'),
    ])),
    'allowed_origins_patterns' => [],
    'allowed_headers' => ['*'],
    'exposed_headers' => ['Retry-After'],
    'max_age' => 86400,
    'supports_credentials' => false,
];
