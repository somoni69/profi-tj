# Profi TJ — бэкенд

Модульный монолит на Laravel 12: API для сайта, приложения и операторской панели, плюс админка Filament.

Контракт API: [docs/api-contract.md](../docs/api-contract.md). Деплой: [docs/railway-backend.md](../docs/railway-backend.md).

## Стек

- PHP 8.4, Laravel 12, Octane на FrankenPHP
- Filament 3 (`/admin`), Sanctum, spatie/laravel-data
- PostgreSQL + PostGIS и Redis в бою, SQLite `:memory:` в тестах
- Railway Buckets (S3) для файлов
- Pest 3, Pint

## Установка и тесты

```bash
composer install
cp .env.example .env
php artisan key:generate
php artisan test
php vendor/bin/pint --test
```

Тестам не нужны PostgreSQL и Redis: `phpunit.xml` сам задаёт SQLite в памяти, кэш `array` и очередь `sync`.
Проверки, которые есть только в PostgreSQL, выполняет отдельный джоб CI `backend-pgsql`.

`.env.example` рассчитан на бой (`pgsql`, `redis`). Чтобы посмотреть каталог локально, задайте в `.env`
`DB_CONNECTION=sqlite`, `CACHE_STORE=file`, `QUEUE_CONNECTION=sync`, `SESSION_DRIVER=file`, уберите `DB_DATABASE`
и выполните:

```bash
touch database/database.sqlite
php artisan migrate --seed
```

Сидер создаёт 6 городов, 5 районов Душанбе, 5 корневых категорий и 25 подкатегорий. Повторный запуск ничего не дублирует.

ИИ-агентам запускать `serve`, `octane:start`, `queue:work`, PostgreSQL и Redis на машине разработчика нельзя
([AGENTS.md](../AGENTS.md)).

## Структура

```
app/
├── Console/Commands/     выдача доступа в админки, чистка push
├── Enums/                общие статусы и роли
├── Filament/             админка /admin
├── Http/                 JSON API операторской панели, /health, middleware
├── Modules/
│   ├── Auth/             вход по коду, профиль, удаление аккаунта
│   ├── Billing/          кошелёк, журнал операций, пополнение, вебхуки
│   ├── Catalog/          города, районы, категории
│   ├── Chat/             чаты и фото в них
│   ├── Orders/           заказы, отклики, заявки с сайта, подбор мастеров, push
│   ├── Reviews/          отзывы, рейтинг, жалобы
│   ├── Specialist/       анкеты, услуги, портфолио, анкеты мастеров с сайта
│   └── Verification/     проверка паспорта
├── Providers/
└── Support/              UUID v7, гео, push, журнал действий администраторов
```

Маршруты модулей лежат в `app/Modules/*/routes/api.php`, маршруты операторской панели — в `routes/admin.php`.
У всех префикс `/api/v1`.

### Правила

- Модули обращаются друг к другу через `Contracts/`, DTO и события. Исключения перечислены в [AGENTS.md](../AGENTS.md).
- Баланс меняется только через `WalletService`: строка в `wallet_transactions` внутри транзакции с `lockForUpdate()`.
- Публичные ID — UUID v7 (`HasVersion7Uuids`). Деньги — `decimal(10,2)`, в API строкой.
- Колонки и запросы PostGIS выполняются только на `pgsql`. На SQLite работают пары широта и долгота.

### Как добавить логику в модуль

1. Напишите сервис в `Services/`, при необходимости — интерфейс в `Contracts/`.
2. Привяжите интерфейс к сервису в `{Module}ServiceProvider::register()`.
3. Добавьте контроллер, FormRequest и маршрут в `routes/api.php` модуля. Закрытые маршруты оборачивайте в `auth:sanctum`.
4. Покройте тестом в `tests/Feature/{Module}/`.
5. Обновите [docs/api-contract.md](../docs/api-contract.md), если изменился API.

## Команды

| Команда | Что делает | Запуск |
|---|---|---|
| `profi:admin-login <логин>` | Создаёт администратора операторской панели. Пароль печатается один раз, `--reset` выдаёт новый | вручную |
| `profi:make-admin <телефон>` | Даёт существующему пользователю роль `admin` или `moderator` (`--role=`) | вручную |
| `catalog:export [файл]` | Выгружает каталог в JSON для контрактных тестов сайта | вручную |
| `orders:cancel-stale` | Отменяет заказы без выбранного мастера старше 7 дней | каждый час |
| `billing:refund-expired-bids` | Возвращает деньги за отклики по отменённым заказам | каждый час |
| `billing:reconcile-pending-invoices` | Сверяет зависшие счета на пополнение | каждый час |
| `billing:prune-webhook-quarantine` | Чистит карантин вебхуков | каждый час |
| `billing:prune-webhook-events` | Чистит события вебхуков | раз в сутки |
| `orders:prune-idempotency-records` | Чистит ключи идемпотентности | раз в сутки |
| `push-deliveries:prune` | Чистит отметки о доставке push | раз в сутки |

## Боевая среда

Один Docker-образ работает как три сервиса Railway, рядом стоят PostGIS и Redis:

| Сервис | Команда старта | Роль |
|---|---|---|
| `api-core` | `sh docker/start-api.sh` | миграции, затем API и Filament |
| `queue-worker` | `sh docker/start-worker.sh` | очереди `high`, `default`, `low` |
| `scheduler` | `sh docker/start-scheduler.sh` | команды по расписанию из таблицы выше |

Без воркера не уходят SMS и push и не зачисляются оплаты. Без планировщика не возвращаются деньги за отклики.

Проверка состояния:

- `GET /up` — процесс отвечает.
- `GET /health` — база, кэш, хранилище, очередь. Код 503, если недоступны база или кэш. При сбое хранилища код 200 и `status: "degraded"`.

У каждого ответа API есть `X-Request-Id`, по нему запрос находится в логах.

## Переменные окружения

Полный список с пояснениями — в [`.env.example`](.env.example), боевые значения для Railway — в
[docs/railway-backend.md](../docs/railway-backend.md). Копировать `.env.example` в Railway целиком нельзя.

| Группа | Переменные | Если не задать |
|---|---|---|
| Коды входа | `TELEGRAM_GATEWAY_TOKEN`, `OSONSMS_LOGIN`, `OSONSMS_PASSWORD` | код не доставляется, войти по телефону нельзя |
| Файлы | `STORAGE_*`, `MEDIA_*`, `KYC_*` | фото и паспорта не сохраняются |
| Оплата | `PAYMENTS_MODE`, `SMARTPAY_*`, `ALIF_*`, `DCNEXT_*`, `ESKHATA_*` | пополнение отвечает 503 |
| Push | `PUSH_DRIVER=fcm`, `FCM_PROJECT_ID`, `FCM_CREDENTIALS_BASE64` | уведомления только пишутся в лог |
| CORS | `WEB_LANDING_URL` | разрешён только `https://profi.tj` и локальный адрес |

`OTP_FIXED_CODE` действует только при `APP_ENV=local` или `testing`. В бою его не задавайте.
