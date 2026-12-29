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
        // PATCH /auth/* (смена активной роли, FCM-токен) — по пользователю.
        'auth_update_per_minute' => (int) env('AUTH_UPDATE_RATE_LIMIT', 20),
        // Загрузка файлов (портфолио): дорогой запрос — файлы
        // уходят в хранилище, строки пишутся в БД. Без своего потолка общий лимит
        // API (60/мин) допускал бы десятки мегабайт в минуту на аккаунт.
        'portfolio_upload_per_minute' => (int) env('PORTFOLIO_UPLOAD_RATE_LIMIT', 10),
    ],

    'billing' => [
        // Один раз за чат с одним мастером, платит клиент.
        'chat_price_tjs' => '5.00',
        // Пакеты откликов для мастеров.
        'plans' => [
            ['code' => 'usto', 'name_ru' => 'Усто', 'name_tg' => 'Усто', 'responses' => 10, 'price_tjs' => '100.00'],
            ['code' => 'usto_plus', 'name_ru' => 'Усто+', 'name_tg' => 'Усто+', 'responses' => 15, 'price_tjs' => '150.00'],
            ['code' => 'usto_pro', 'name_ru' => 'Усто Про', 'name_tg' => 'Усто Про', 'responses' => 30, 'price_tjs' => '250.00'],
        ],
        // Куда переводить деньги: карта или номер кошелька и имя получателя.
        // Пусто — заявки на оплату не принимаются.
        'payment_details' => env('PAYMENT_DETAILS'),
    ],

    'orders' => [
        // Через сколько дней после создания заказ без выбранного мастера
        // отменяется сам (orders:cancel-stale).
        'stale_after_days' => (int) env('ORDER_STALE_AFTER_DAYS', 7),
    ],

    // Сроки хранения служебных таблиц: команды чистят их ежедневно.
    'records' => [
        // Записи идемпотентности (одна на каждый денежный/создающий POST):
        // нужны для повтора с тем же ключом, дальше клиент всё равно приходит
        // с новым ключом.
        'idempotency_retention_days' => (int) env('IDEMPOTENCY_RETENTION_DAYS', 30),
        // Архив платёжных вебхуков: обработанные события и карантин
        // (billing:prune-webhook-events).
        'webhook_event_retention_days' => 30,
        'webhook_quarantine_ttl_hours' => 168,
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
