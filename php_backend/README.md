# Profi TJ — Backend Core (Laravel 12, модульный монолит)

Маркетплейс мастеров в Таджикистане (аналог Profi.ru). Единое приложение
«клиент ↔ специалист», вход по OTP (`+992`), pay-per-lead биллинг с
неизменяемым ledger, KYC-верификация паспорта, чаты, отзывы, UGC-модерация.

Спека: `../ROADMAP.md`, правила агентов: `../AGENTS.md`,
API-контракт: `../docs/api-contract.md`.

## Стек

- PHP 8.4 + Laravel 12 + **Octane (FrankenPHP)** — прод на Railway (Docker)
- **Filament v3** — админ-панель (`/admin`, ресурсы добавляет wave-2)
- **Sanctum** — API-токены, **spatie/laravel-data** — DTO
- PostgreSQL 16 + PostGIS (прод), **SQLite `:memory:` (тесты)**
- Redis (кэш/очереди прод), Predis, Cloudflare R2 (`public_media`, `private_kyc`)
- **Pest 3** — тесты

## Важно: сервер локально НЕ поднимается

На дев-машине запрещены `artisan serve`, `octane:start`, `queue:work`,
PostgreSQL, Redis. Только код и тесты на SQLite. Прод поднимается на Railway.

## Архитектура

```
app/
├── Enums/                  # shared kernel: UserRole, OrderStatus, BidStatus, ...
├── Support/
│   ├── Concerns/HasVersion7Uuids.php   # UUID v7 для всех публичных PK
│   ├── Contracts/PushNotifierInterface.php
│   └── Geo/GeoSchema.php               # PostGIS guard (pgsql-only колонки)
├── Providers/ModulesServiceProvider.php # регистрирует все модули
└── Modules/
    ├── Auth/          # User, OTP-контракт (OtpSenderInterface)
    ├── Catalog/       # City, District, Category
    ├── Specialist/    # SpecialistProfile, SpecialistService, SpecialistPortfolioItem
    ├── Verification/  # PassportVerification (KYC, private_kyc)
    ├── Orders/        # Order, OrderAttachment, OrderBid
    ├── Billing/       # Wallet, WalletTransaction (immutable ledger), PaymentInvoice
    ├── Chat/          # Chat, ChatMessage
    └── Reviews/       # Review, Report
```

Каждый модуль: `{Module}ServiceProvider.php`, `Contracts/`, `Models/`,
`Services/`, `Http/Controllers/`, `Http/Requests/`, `Events/`, `Jobs/`,
`DTOs/`, `routes/api.php`.

Правила (AGENTS.md): кросс-модульные обращения — только через `Contracts/`,
DTO и события; баланс — только строками `wallet_transactions` внутри
`DB::transaction` + `lockForUpdate` (бонус списывается первым); все PK —
UUID v7; деньги — `decimal:2` строки (`"5.00"`); локализация `name_ru`/`name_tg`.

### Как wave-2 агенту добавить бизнес-логику модуля

1. **Сервис**: `app/Modules/{M}/Services/MyService.php`, реализует контракт
   из `app/Modules/{M}/Contracts/`.
2. **Биндинг**: в `{M}ServiceProvider::register()`:
   `$this->app->bind(Contracts\MyInterface::class, Services\MyService::class);`
3. **Контроллер**: `app/Modules/{M}/Http/Controllers/MyController.php`
   (+ FormRequest в `Http/Requests/`).
4. **Маршруты**: `app/Modules/{M}/routes/api.php` — уже грузятся с префиксом
   `api/v1` и middleware `api`; `auth:sanctum` навешивайте внутри своих групп:
   `Route::middleware('auth:sanctum')->group(...)`.
5. **Тесты**: `tests/Feature/{M}/` (RefreshDatabase подключён автоматически
   в `tests/Pest.php`), фабрики моделей — в `database/factories/`.

`config/profi.php` и миграции владеет core-агент: нужные изменения — в отчёт.

## Тесты (SQLite :memory:)

```bash
export PATH="/c/Users/Farzod/tools/php:$PATH"   # Windows, Git Bash
cd php_backend
php artisan test            # или: php vendor/bin/pest
```

`phpunit.xml` фиксирует: `DB_CONNECTION=sqlite`, `DB_DATABASE=:memory:`,
`CACHE_STORE=array`, `QUEUE_CONNECTION=sync`, `SESSION_DRIVER=array`,
`MAIL_MAILER=array`, `BROADCAST_CONNECTION=log`, `FILESYSTEM_DISK=local`.
PostGIS-колонки (`base_location`, `location`) создаются только на `pgsql`
(guard `App\Support\Geo\GeoSchema`); на SQLite приложение работает через
пары `lat/lng decimal(10,7)`.

Локальный `.env` — SQLite-файл `database/database.sqlite`:

```bash
php artisan migrate:fresh --seed   # каталог РТ: 6 городов, районы, 30 категорий
```

Wave-1 тесты: `tests/Feature/Core/` — миграции, сидер (идемпотентность),
UUID v7, relations, immutable ledger.

## Деплой на Railway (4 сервиса)

1. **PostgreSQL 16** — включить расширение PostGIS (`CREATE EXTENSION postgis;`).
2. **Redis 7** — кэш, очереди, rate limiting.
3. **api-core** — этот репозиторий, Dockerfile (`dunglas/frankenphp:1-php8.4-alpine`,
   Octane FrankenPHP, 4 воркера). Env — по `.env.example`
   (`DB_CONNECTION=pgsql`, `REDIS_*`, `OCTANE_SERVER=frankenphp`, R2/платежи/FCM).
   Старт: `migrate --force && config:cache && route:cache && octane:frankenphp`.
4. **queue-worker** — тот же образ, Start Command:
   `php artisan queue:work redis --sleep=3 --tries=3`.

Файлы пользователей — только в Cloudflare R2: `public_media` (аватарки,
портфолио, фото заказов) и `private_kyc` (паспорта; доступ из админки через
`temporaryUrl(+5 min)`). На диске контейнера файлы не хранятся.

## Отклонения/заметки wave-1

- Laravel 12.73: фреймворковый `HasUuids` уже генерирует UUID v7; трейт
  `App\Support\Concerns\HasVersion7Uuids` фиксирует v7 явно (имя из спеки).
- `personal_access_tokens` (Sanctum) — служебная таблица с autoincrement `id`,
  `tokenable` — `uuidMorphs` под UUID-пользователей.
- В каталоге 25 подкатегорий (20 из ТЗ + 5 дополнительных, по одной на корень),
  чтобы попасть в диапазон «25–30 подкатегорий» из тест-плана.
- Районов Душанбе 5 (включая «103 мкр» из ТЗ).