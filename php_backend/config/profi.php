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

    // Часовой пояс операторов: «сегодня», даты и журнал в обеих админках.
    // Само приложение и БД остаются в UTC.
    'admin_timezone' => env('ADMIN_TIMEZONE', 'Asia/Dushanbe'),

    'otp' => [
        'ttl' => (int) env('OTP_TTL', 300),
        'resend_seconds' => (int) env('OTP_RESEND_SECONDS', 60),
        'daily_limit' => (int) env('OTP_DAILY_LIMIT', 5),
        // Дневной лимит отправки OTP по IP (защита от SMS/звонкового флуда).
        // Не жмём сильнее: за одним IP мобильного оператора много людей.
        'ip_daily_limit' => (int) env('OTP_IP_DAILY_LIMIT', 100),
        // Общий потолок отправок в сутки на весь сервис: предел счёта за шлюз.
        'global_daily_limit' => (int) env('OTP_GLOBAL_DAILY_LIMIT', 2000),
        // Фиксированный код — ТОЛЬКО для local/testing (задаётся OTP_FIXED_CODE).
        // В проде дефолт null: код всегда генерируется случайно.
        'fixed_code' => env('OTP_FIXED_CODE'),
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

    'site' => [
        // Общий секрет с серверами сайта и панели (App\Http\Middleware\TrustedSiteClient).
        // Пусто — IP гостя от них не принимается.
        'api_key' => env('SITE_API_KEY'),
    ],

    'rate_limits' => [
        // Общий лимит API на пользователя/IP (лимитер 'api' в AppServiceProvider).
        'api_per_minute' => (int) env('API_RATE_LIMIT', 60),
        // Сервер сайта с верным SITE_API_KEY, когда он ходит сам, без гостя.
        'site_per_minute' => (int) env('SITE_RATE_LIMIT', 600),
        // GET /health: отдельный лимит на IP (проверка ходит в БД, кэш и хранилище).
        'health_per_minute' => (int) env('HEALTH_RATE_LIMIT', 60),
        'otp_send_per_minute' => (int) env('OTP_SEND_RATE_LIMIT', 5),
        'orders_per_minute' => (int) env('ORDERS_RATE_LIMIT', 10),
        'chat_messages_per_minute' => (int) env('CHAT_MESSAGES_RATE_LIMIT', 20),
        'wallet_topup_per_minute' => (int) env('WALLET_TOPUP_RATE_LIMIT', 10),
        'webhooks_per_minute' => (int) env('WEBHOOKS_RATE_LIMIT', 30),
        // PATCH /auth/* (смена активной роли, FCM-токен) — по пользователю.
        'auth_update_per_minute' => (int) env('AUTH_UPDATE_RATE_LIMIT', 20),
        // Загрузка файлов (портфолио): дорогой запрос — файлы
        // уходят в хранилище, строки пишутся в БД. Без своего потолка общий лимит
        // API (60/мин) допускал бы десятки мегабайт в минуту на аккаунт.
        'portfolio_upload_per_minute' => (int) env('PORTFOLIO_UPLOAD_RATE_LIMIT', 10),
    ],

    'billing' => [
        'bid_refund_after_hours' => 48,
        'min_topup_tjs' => '10.00',
        'pending_invoice_after_hours' => 24,
    ],

    'orders' => [
        // Через сколько дней после создания заказ без выбранного мастера
        // отменяется сам (orders:cancel-stale), а отклики без открытых
        // контактов возвращаются.
        'stale_after_days' => (int) env('ORDER_STALE_AFTER_DAYS', 7),
    ],

    // Сроки хранения служебных таблиц: команды чистят их ежедневно.
    'records' => [
        // Записи идемпотентности (одна на каждый денежный/создающий POST):
        // нужны для повтора с тем же ключом, дальше клиент всё равно приходит
        // с новым ключом.
        'idempotency_retention_days' => (int) env('IDEMPOTENCY_RETENTION_DAYS', 30),
        // События платёжных вебхуков (дедупликация повторов).
        'webhook_event_retention_days' => (int) env('WEBHOOK_EVENT_RETENTION_DAYS', 30),
    ],

    'payments' => [
        // template — пополнение выключено: шаблонный checkout банка клиенту не отдаётся.
        // live — только после сверки адаптера с документацией провайдера и непустых
        // merchant_id, secret и base_url у этого провайдера.
        'mode' => env('PAYMENTS_MODE', 'template'),
        // Допустимое расхождение времени вебхука (сек) для защиты от replay.
        'webhook_tolerance_seconds' => (int) env('PAYMENTS_WEBHOOK_TOLERANCE', 300),
        // Карантин неопознанных/невалидных вебхуков: TTL и потолок по числу строк.
        // Без этого таблица карантина растёт бесконечно.
        'webhook_quarantine_ttl_hours' => (int) env('PAYMENTS_WEBHOOK_QUARANTINE_TTL_HOURS', 168),
        'webhook_quarantine_max_rows' => (int) env('PAYMENTS_WEBHOOK_QUARANTINE_MAX_ROWS', 1000),
        // Отметки о брошенных пополнениях (pending_timeout) считаются отдельно:
        // в общем потолке они вытесняли бы настоящие расхождения платежей.
        'webhook_quarantine_max_pending_rows' => 1000,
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
        // Сколько дней хранить отметки о доставленных push (таблица
        // push_deliveries). Нужны, чтобы повторный запуск job'а подбора
        // мастеров не слал второе уведомление. Старше этого срока записи
        // чистит artisan-команда push-deliveries:prune (ежедневно).
        'delivery_retention_days' => (int) env('PUSH_DELIVERY_RETENTION_DAYS', 30),
    ],

    // Лента уведомлений в приложении (модуль Notifications).
    'notifications' => [
        'retention_days' => (int) env('NOTIFICATION_RETENTION_DAYS', 90),
    ],

    'geo' => [
        'default_radius_km' => (int) env('GEO_DEFAULT_RADIUS_KM', 15),
    ],

];
