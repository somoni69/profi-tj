# Сборка бэкенда Profi TJ на Railway

Инструкция для агента, который поднимает Laravel-монолит. Источник правды — файлы в репозитории на момент сборки, не черновик в `ROADMAP.md` §6 и не старый абзац «4 сервиса» (он заменён ссылкой сюда).

Репозиторий: `https://github.com/somoni69/profi-tj.git`, ветка `main`.
Код бэкенда: `php_backend/`. Это монорепо. Рядом лежат `web_landing/`, `admin-panel/`, `app_flutter/`. Их в этот проект Railway не добавлять.

## Жёсткие границы

- На машине разработчика (Windows) не запускать `php artisan serve`, `octane:start`, `queue:work`, `schedule:work`, PostgreSQL, Redis, `npm run dev`. Образ собирает Railway из git.
- Секреты не коммитить и не писать в этот файл. `APP_KEY`, пароли БД, токены OTP, ключи хранилища и эквайринга живут только в переменных Railway.
- Не подкладывать `docker/FrankenPHP/Caddyfile`. Такого файла нет. `octane:frankenphp` пишет конфиг Caddy сам.
- Не вставлять команду старта из `ROADMAP.md` §6. Там нет планировщика, у воркера нет `--timeout=60`, и `route:cache` уронит контейнер.
- Не создавать обычный Postgres из кнопки Database → PostgreSQL. В миграциях на `pgsql` появляется тип `GEOGRAPHY(POINT, 4326)` (`App\Support\Geo\GeoSchema`). Без PostGIS первый `migrate` падает.
- Не ставить `QUEUE_CONNECTION=sync` и не выкидывать воркер или планировщик, чтобы уложиться в лимит сервисов. Очередь зачисляет вебхуки оплаты, шлёт SMS-fallback OTP, матчит мастеров и пересчитывает рейтинг. Планировщик раз в час запускает `billing:refund-expired-bids` и `billing:reconcile-pending-invoices`. Без этих двух процессов деньги расходятся.
- Если текущий тариф не вмещает пять сервисов, остановиться и написать об этом. Не «упрощать» схему.
- Боевая модерация — Filament по пути `/admin` внутри этого образа. Каталог `admin-panel/` — отдельный демо-фронт, к этому деплою не относится.
- `trustProxies(at: '*')` в `bootstrap/app.php` доверяет только IP, который непосредственно подключился к контейнеру (прокси Railway), а не всю цепочку `X-Forwarded-For`. Не менять это на список чужих IP и не убирать. Уточнение (проверено по коду Symfony/Laravel): доверие относится к ближайшему hop, но `$request->ip()` всё равно читает цепочку `X-Forwarded-For` и возвращает **последний недоверенный** её элемент. Поэтому клиентский `X-Forwarded-For` нельзя пересылать в API (лендинг этого не делает), а лимиты, которые нельзя обойти перебором IP, продублированы по номеру телефона и по user id.

## Что Railway должен собрать

Перед подключением репозитория в git, с которого идёт деплой, должны быть такие факты. Если в `origin/main` их ещё нет, сначала закоммитить и запушить, потом создавать сервисы. Railway собирает коммит, а не локальную папку.

1. `php_backend/Dockerfile` не содержит `COPY docker/FrankenPHP/Caddyfile`. Перед `USER www-data` есть `chown` на `/app/storage`, `/app/bootstrap/cache`, `/data`, `/config`. `HEALTHCHECK` смотрит `http://127.0.0.1:${PORT:-8000}/up`. Базовые образы зафиксированы по digest: `FROM dunglas/frankenphp:1-php8.4-alpine@sha256:…` и `COPY --from=composer:2@sha256:…` — мутабельные теги тянут новый frankenphp/composer в каждый релиз без правок в репозитории. Digest — мультиплатформенный OCI-индекс, amd64/arm64 выбираются как раньше. Требуется BuildKit (Railway собирает им).
2. `php_backend/docker/start-api.sh` сначала подключает `prepare-runtime.sh` (ждёт PostGIS и Redis, при наличии ключа пишет FCM в `/tmp`), затем `migrate --force --isolated`, `config:cache` и `octane:frankenphp`. Строки `route:cache` нет.
3. `php_backend/docker/start-worker.sh` крутит `queue:work` в `while true` по очередям `high,default,low` (см. «Приоритеты очередей»). `--timeout=60` меньше `retry_after` 90. `--max-time=3600` остаётся, но выход с кодом 0 больше не останавливает контейнер. Перед стартом выставляет `APP_ENV=production` и `APP_DEBUG=false` по умолчанию.
4. `php_backend/docker/start-scheduler.sh` так же крутит `schedule:work` в цикле. Системный cron не настраивать. `APP_ENV=production` и `APP_DEBUG=false` — те же дефолты, что в `start-api.sh`.
5. `php_backend/config/octane.php` → `caddy.env.CADDY_GLOBAL_OPTIONS` содержит `auto_https disable_redirects` и `trusted_proxies static private_ranges`. Переменную `CADDY_GLOBAL_OPTIONS` в панели Railway не задавать: Octane всё равно подставляет свою, а этот ключ конфига её перекрывает.
6. `bootstrap/app.php` содержит `$middleware->trustProxies(at: '*');`. Не удалять.
7. `.dockerignore` исключает `.env`, `.env.*`, `vendor`, `tests`. Файл `.env` в образ не попадает. Конфиг читается из переменных Railway в момент старта.

Локально образ не собирать.

## Пять сервисов одного проекта

Один проект Railway, одно окружение `production`, один регион у всех сервисов. Имена сервисов писать точно так, как в таблице: от них зависят ссылки `${{...}}`.

| Сервис | Откуда | Публичный домен | Start Command |
|---|---|---|---|
| `PostGIS` | шаблон [PostGIS 3.6 / Postgres 18](https://railway.com/deploy/postgis-36-spatial-database-on-postgres-) | нет | не менять, это образ базы |
| `Redis` | Database → Redis | нет | не менять |
| `api-core` | этот git-репозиторий | да | `sh docker/start-api.sh` |
| `queue-worker` | тот же репозиторий и тот же образ | нет | `sh docker/start-worker.sh` |
| `scheduler` | тот же репозиторий и тот же образ | нет | `sh docker/start-scheduler.sh` |

Шаблон PostGIS может назваться иначе на канвасе. Переименовать сервис в `PostGIS`. Если шаблон создал второй, обычный Postgres, удалить его до первого деплоя API. Расширения `postgis` должны быть включены в той базе, на которую указывает `DATABASE_URL` этого сервиса (у шаблона это делается на первом старте).

Проверка базы, до деплоя API. Подключиться к `PostGIS` из панели Railway (Query / Connect) и выполнить:

```sql
SELECT PostGIS_Version();
```

Нужна непустая версия. Если запрос отвечает, что функции нет:

```sql
CREATE EXTENSION IF NOT EXISTS postgis;
```

Повторить `SELECT`. Публичный TCP-прокси базе не открывать.

`Redis` оставить приватным. Наружу не публиковать.

## Порядок

1. Создать проект и добавить шаблон PostGIS. Дождаться, пока сервис станет healthy. Проверить `PostGIS_Version()`.
2. Добавить Redis. Дождаться healthy.
3. Убедиться, что нужный коммит уже в `origin/main`.
4. Добавить сервис `api-core` из GitHub-репозитория. Настроить его по разделу ниже. Задеплоить и дождаться `200` на `/up`.
5. В уже запущенном контейнере `api-core` один раз выполнить сид каталога.
6. Добавить `queue-worker` и `scheduler` с теми же переменными, но со своими Start Command и без домена.
7. Выдать первого админа только после того, как OTP реально доставляется. До этого `/admin` откроется, но войти нельзя.

Воркер и планировщик не деплоить раньше успешного migrate API: таблиц ещё нет, процессы будут перезапускаться с ошибками. Это порядок первой сборки. Релиз, который добавляет имя очереди, выкатывается наоборот, воркер первым: см. ниже.

## Приоритеты очередей

| Очередь | Задачи |
|---|---|
| `high` | `SendOtpJob` (SMS с кодом входа), `ProcessPaymentWebhookJob` (зачисление оплаты) |
| `default` | всё остальное: личные push (`SendPushJob`, `DeliverPushJob`: отклик, выбор мастера, чат, паспорт, пополнение), `MatchSpecialistsJob`, пересчёт рейтинга, удаление KYC-фото, доделка удаления аккаунта (`FinishAccountDeletionJob`) |
| `low` | массовая рассылка: push о новом заказе, те же `SendPushJob`, но поставленные из `MatchSpecialistsJob` |

Воркер один. Перед каждой задачей он смотрит очереди слева направо, поэтому код входа ждёт только уже начатую задачу и другие `high`, а не всю рассылку. Личный push («вас выбрали») рассылку о новом заказе тоже не ждёт. Приоритет строгий: пока есть `high` и `default`, рассылка стоит. Имена `high` и `low` заданы в `app/Support/Queue/QueueName.php`. Имя `default` берётся из `REDIS_QUEUE`, и `start-worker.sh` читает ту же переменную.

**Выкатка: `queue-worker` первым.** Старый воркер слушает только `default`. Если новый `api-core` поднимется раньше, SMS с кодами, зачисления и рассылка о новых заказах лягут в `high` и `low` и будут ждать нового воркера. Они не теряются, но код живёт 5 минут и может устареть.

1. Выкатить `queue-worker`. Проверить во вкладке Console сервиса: `ps -o pid,args | grep queue:work` показывает `--queue=high,default,low`. В логе имён очередей нет. Новый воркер совместим со старым API.
2. Затем `api-core` и `scheduler`.

Если на сервисах включён автодеплой из `main`, один пуш запускает все три сразу и порядок не гарантирован. Тогда либо сначала запушить только `docker/start-worker.sh` и дождаться воркера, либо на время выключить автодеплой у `api-core` и `scheduler`.

Задачи, уже лежащие в `default` (включая отложенные повторы), новый воркер доработает: очередь остаётся в списке. Переносить или чистить ничего не нужно.

Откат в обратном порядке: сначала `api-core` и `scheduler`, потом дождаться, пока `high` и `low` опустеют, и только затем `queue-worker`. `queue:clear redis` без `--queue` чистит только `default`; остальные указывать явно.

## Настройка трёх сервисов приложения

Для `api-core`, `queue-worker` и `scheduler` одинаково:

- Source: репозиторий `somoni69/profi-tj`, ветка `main`.
- Settings → Root Directory: `/php_backend`.
- Builder: Dockerfile. Файл — `Dockerfile` внутри этого корня. Отдельный `railway.toml` не создавать.
- Watch Paths: `/php_backend/**`, чтобы коммиты лендинга и Flutter не пересобирали бэкенд.
- Replicas: `1`. Планировщик так и оставить на одной реплике. У API и воркера больше одной реплики не ставить, пока первый прогон не зелёный.
- Volume не подключать. Файлы пользователей в контейнере не хранятся. JSON Firebase тоже не класть на Volume.
- Pre-deploy command оставить пустым. Миграции уже внутри `start-api.sh`. Второй migrate в pre-deploy не добавлять.
- Restart Policy оставить `On Failure`, если тариф не даёт `Always`. На Free и Trial `Always` недоступен, а дефолт `On Failure` не поднимает процесс, который вышел с кодом 0. Воркеру и планировщику это больше не нужно: оба скрипта сами перезапускают artisan в цикле. `Always` на платном тарифе можно включить как вторую сетку, если упадёт сам shell. Не считать тихий `Success` / `Completed` у воркера нормой: после этой правки процесс не должен завершаться раз в час.

Только у `api-core`:

- Settings → Networking → Public Networking → Generate Domain.
- Healthcheck Path: `/up`.
- Healthcheck timeout: не меньше 300 секунд. Первый старт ждёт `migrate --isolated`, и только потом слушает порт.
- Target port домена не хардкодить. Процесс слушает переменную `PORT`, которую Railway подставляет сам. Свою переменную `PORT` не задавать.

У `queue-worker` и `scheduler` публичный домен не генерировать. Healthcheck Path не ставить: эти процессы не открывают HTTP.

## Переменные

Один и тот же набор повесить на все три сервиса приложения. Удобно завести shared variables окружения и подключить их к `api-core`, `queue-worker`, `scheduler`. На `PostGIS` и `Redis` эти переменные не копировать.

`APP_KEY` сгенерировать один раз на машине разработчика, без подъёма сервера:

```bash
cd php_backend
php artisan key:generate --show
```

Вставить вывод (`base64:...`) в переменную. Один и тот же ключ на всех трёх сервисах. В репозиторий не класть.

Имена в `${{ }}` — имена сервисов из таблицы. Если сервис называется иначе, подставить фактическое имя, не выдумывать хост `127.0.0.1`.

| Переменная | Значение |
|---|---|
| `APP_NAME` | `Profi TJ` |
| `APP_ENV` | `production` |
| `APP_DEBUG` | `false` |
| `APP_KEY` | ключ из `key:generate --show` |
| `APP_URL` | `https://${{api-core.RAILWAY_PUBLIC_DOMAIN}}` |
| `APP_LOCALE` | `ru` |
| `APP_FALLBACK_LOCALE` | `ru` |
| `LOG_CHANNEL` | `stderr` |
| `LOG_LEVEL` | `warning` |
| `DB_CONNECTION` | `pgsql` |
| `DB_URL` | `${{PostGIS.DATABASE_URL}}` |
| `DB_SSLMODE` | `prefer` |
| `REDIS_CLIENT` | `phpredis` |
| `REDIS_URL` | `${{Redis.REDIS_URL}}` |
| `CACHE_STORE` | `redis` |
| `QUEUE_CONNECTION` | `redis` |
| `REDIS_QUEUE` | не задавать. Если задана, значение одинаковое на всех трёх сервисах и не `high`/`low` |
| `SESSION_DRIVER` | `redis` |
| `SESSION_LIFETIME` | `120` |
| `SESSION_SECURE_COOKIE` | `true` |
| `BROADCAST_CONNECTION` | не задавать. Пакета Reverb нет, событий `ShouldBroadcast` нет. Значение `reverb` из `.env.example` не копировать |
| `FILESYSTEM_DISK` | `public_media` |
| `OCTANE_SERVER` | `frankenphp` |
| `OCTANE_HTTPS` | `true` |
| `OCTANE_WORKERS` | `2`, если у сервиса меньше 1 ГБ RAM. Иначе не задавать: скрипт возьмёт 4 |
| `WEB_LANDING_URL` | точный origin лендинга, без слэша на конце, например `https://profi.tj` |
| `WEB_LANDING_URL_LOCAL` | пустая строка. Иначе в CORS останется `http://localhost:3000` |
| `MAIL_MAILER` | `log` |
| `PUSH_DRIVER` | `log` |
| `GEO_DEFAULT_RADIUS_KM` | `15` |
| `OTP_TTL` | `300` |
| `OTP_RESEND_SECONDS` | `60` |
| `OTP_DAILY_LIMIT` | `5` |
| `OTP_IP_DAILY_LIMIT` | `100` — суточный потолок отправок OTP с одного IP (за IP мобильного оператора много людей) |
| `OTP_GLOBAL_DAILY_LIMIT` | `2000` — суточный потолок отправок OTP на весь сервис, предел счёта за шлюз |
| `OTP_SEND_RATE_LIMIT` | `5` — запросов `POST /auth/send-otp` в минуту с одного IP |
| `API_RATE_LIMIT` | `60` — общий предохранитель API на пользователя/мин |
| `ORDERS_RATE_LIMIT` | `10` — `POST /orders` в минуту на пользователя |
| `CHAT_MESSAGES_RATE_LIMIT` | `20` — сообщений чата в минуту на пользователя |
| `WALLET_TOPUP_RATE_LIMIT` | `10` — `POST /wallet/topup` в минуту на пользователя |
| `WEBHOOKS_RATE_LIMIT` | `30` — вебхуков платёжного провайдера в минуту с IP |
| `AUTH_UPDATE_RATE_LIMIT` | `20` — `PATCH /auth/*` (смена роли, FCM-токен) в минуту на пользователя |
| `PAYMENTS_WEBHOOK_QUARANTINE_TTL_HOURS` | `168` — TTL записей карантина вебхуков (7 суток) |
| `PAYMENTS_WEBHOOK_QUARANTINE_MAX_ROWS` | `1000` — потолок по числу строк карантина вебхуков |

Не задавать:

- `DB_HOST`, `DB_PORT`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`. Laravel берёт `DB_URL`. Значения `127.0.0.1` / `profi` из `.env.example` указывают в никуда.
- `DATABASE_URL` и `DATABASE_PUBLIC_URL`. Приложение читает `DB_URL`, не `DATABASE_URL`. Публичный URL гоняет трафик через TCP-прокси и тарифицируется.
- `REDIS_HOST`, `REDIS_PORT`, `REDIS_PASSWORD`. Строка `null` из примера стала бы паролем. Пароль уже внутри `REDIS_URL`. Публичный `REDIS_PUBLIC_URL` не использовать.
- `CADDY_GLOBAL_OPTIONS`. До процесса Caddy переменная из панели не доходит: Octane собирает окружение сам. Нужные опции уже в `config/octane.php`. Не дублировать их в панели.
- `FCM_CREDENTIALS`. Путь выставляет `prepare-runtime.sh` (`/tmp/fcm-credentials.json`) и только если задан `FCM_CREDENTIALS_BASE64`. Путь из `.env.example` внутри контейнера пустой.
- `SESSION_DOMAIN`. Пусто. Иначе cookie Filament уйдёт на чужой host.
- `OTP_FIXED_CODE`. В production не задавать: фиксированный код работает только при `APP_ENV=local`/`testing`, в конфиге (`config/profi.php`) дефолт пустой. Подробности — в разделе «OTP_FIXED_CODE в production» ниже. Не переключать `APP_ENV` ради входа.
- `PORT`.

`config:cache` в `start-api.sh` запекает переменные при старте контейнера. После смены любой переменной нужен новый деплой, а не правка файла внутри контейнера. Воркер и планировщик конфиг не кэшируют, но их тоже нужно перезапустить, чтобы они увидели новые значения.

### OTP_FIXED_CODE в production

`OTP_FIXED_CODE` в production не задавать вообще. В `config/profi.php` (`'fixed_code' => env('OTP_FIXED_CODE')`) дефолта нет — значение `null`, и `OtpService::generateCode()` берёт фиксированный код только при `APP_ENV=local` или `testing`. То есть на production переменная не подействует в любом случае: код всегда случайный, четырёхзначный, с ведущими нулями.

Не переключать `APP_ENV` ради входа в админку. `APP_ENV=local` на Railway включает не только фиксированный код, но и другие dev-ветки поведения, а `config:cache` запечёт это в контейнер. Фиксированный код — только в локальном `.env` на машине разработчика.

### SESSION_SECURE_COOKIE

`config/session.php` → `'secure' => env('SESSION_SECURE_COOKIE', true)`. Дефолт — `true`: cookie сессии уходит только по HTTPS. На Railway публичный домен с HTTPS, поэтому поведение правильное и переменную можно не задавать; в таблице она указана явно, чтобы значение не зависело от дефолта конфига.

Локальная разработка по HTTP: secure-cookie в HTTP не отправляется, браузер её не примет, и Filament отдаст `419 Page Expired`. Для локальной проверки по HTTP в локальном `.env` (не в репозитории и не на Railway) задать `SESSION_SECURE_COOKIE=false`. На Railway это значение не выставлять — там только HTTPS.

## Сид каталога

Один раз, в уже живом `api-core`. Либо Shell у запущенного деплоя в панели Railway, либо с машины, где выполнен `railway login` и проект привязан:

```bash
railway ssh --service api-core
php artisan db:seed --force
```

`DatabaseSeeder` вызывает `TajikistanCatalogSeeder`: 6 городов, районы Душанбе, 5 корневых категорий и 25 подкатегорий. Повторный запуск идемпотентен (`updateOrCreate` по `slug`). `migrate:fresh` не запускать.

Проверка снаружи:

```bash
curl -fsS "https://<домен-api-core>/up"
curl -fsS "https://<домен-api-core>/api/v1/catalog/cities"
curl -fsS "https://<домен-api-core>/api/v1/catalog/categories"
```

`/up` — `200`. Города и категории — JSON, не пустой `data`, не HTML ошибки. Префикс API — `/api/v1`.

## Первый администратор

Вход Filament (`/admin`) — телефон `+992XXXXXXXXX` и OTP из 4 цифр. Пароля у пользователя нет. `profi:make-admin` только ставит роль `users.role = admin` уже существующему пользователю (`is_admin` выводится из роли; raw `UPDATE users SET is_admin = 1` прав не даёт). Пользователь появляется после успешного `POST /api/v1/auth/verify-otp`.

Пока не заданы `TELEGRAM_GATEWAY_TOKEN` и пара `OSONSMS_LOGIN` / `OSONSMS_PASSWORD`, код никуда не уходит: Telegram-отправитель возвращает неуспех, в очередь встаёт SMS, а SMS без логина тоже неуспешен. Код в production в лог не пишется. Не искать его в логах и не включать `APP_DEBUG`.

Когда шлюз готов, добавить на все три сервиса и передеплоить:

| Переменная | Назначение |
|---|---|
| `TELEGRAM_GATEWAY_TOKEN` | основной канал, Telegram Gateway `sendVerificationMessage` |
| `OSONSMS_LOGIN` | fallback, если Telegram не принял отправку |
| `OSONSMS_PASSWORD` | секрет подписи OsonSMS |
| `OSONSMS_SENDER` | `ProfiTJ`, если имя отправителя уже согласовано |

Дальше:

1. `POST https://<домен>/api/v1/auth/send-otp` с телом `{"phone":"+992XXXXXXXXX"}`.
2. Ввести код из Telegram или SMS в `POST /api/v1/auth/verify-otp`: `{"phone":"+992XXXXXXXXX","code":"...."}`. Ответ содержит токен. Этот токен админских прав не даёт.
3. В контейнере `api-core`: `php artisan profi:make-admin +992XXXXXXXXX`. Команда печатает выданную роль. Если пользователя ещё нет, она завершается с ошибкой и ничего не создаёт.
4. Открыть `https://<домен>/admin`. Страница входа должна открыться без 419. Кнопка «Выслать код», затем код и «Войти». Пускает только роль `admin`/`moderator` и статус active. Если форма входа сразу отвечает `419 Page Expired` или загрузка файла в Filament отвечает `403`, не чинить это сменой `APP_DEBUG`. Смотреть раздел про прокси ниже. Ассеты Filament в репозитории не лежат: образ генерирует их при сборке (`php artisan filament:assets` в Dockerfile); при запуске без Docker шаг нужно выполнить вручную один раз после `composer install`.

### Роли в админке

В `users` есть колонка `role`: `client` (по умолчанию), `specialist` (обычный мастер), `moderator`, `admin`. Поле `is_admin` осталось в базе, но теперь **выводится из роли** (`role = 'admin'` ⇔ `is_admin = true`): запись `is_admin = 1` вручную (raw SQL) больше не выдаёт прав — выдавать роль.

| Роль | Доступ в `/admin` | Разделы |
|---|---|---|
| `client` / `specialist` | нет | — |
| `moderator` | только чтение | Заказы, Жалобы |
| `admin` | полный | + Пользователи, KYC, Финансы, Заявки, Категории |

Модератор не может отменять заказы и решать жалобы (действия скрыты и дополнительно проверяются на сервере). Телефон клиента в заказе и телефон мастера в отклике модератор не видит — эти колонки только у `admin` (и в Next-панели модератору телефоны не отдаются).

После выкатки миграции `2026_12_04_000002_add_role_to_users_table.php` у всех существующих `is_admin = true` роль станет `admin` (backfill в миграции). Первое назначение модератора — `php artisan tinker` → `$u->role = 'moderator'; $u->save();` (или временно `is_admin = false` и роль вручную: флаг `is_admin` пишет роль автоматически).

`profi:make-admin +992XXXXXXXXX` работает как раньше — ставит роль `admin`.

## Что можно отложить и чем это кончится

Приложение стартует без пунктов ниже. Соответствующие действия будут отказывать, пока переменные пустые.

- Файлы. Два Railway Bucket в том же проекте: `media` (фото заказов, портфолио, чат) и `kyc` (паспорта). Оба закрытые, ключи у них разные. На `api-core` и `queue-worker` (планировщик с файлами не работает) нужны одинаковые переменные, значения — ссылками на бакеты: `STORAGE_ENDPOINT=${{media.ENDPOINT}}`, `STORAGE_REGION=${{media.REGION}}`, `MEDIA_BUCKET=${{media.BUCKET}}`, `MEDIA_ACCESS_KEY_ID=${{media.ACCESS_KEY_ID}}`, `MEDIA_SECRET_ACCESS_KEY=${{media.SECRET_ACCESS_KEY}}`, `KYC_BUCKET=${{kyc.BUCKET}}`, `KYC_ACCESS_KEY_ID=${{kyc.ACCESS_KEY_ID}}`, `KYC_SECRET_ACCESS_KEY=${{kyc.SECRET_ACCESS_KEY}}`. Без них фото и паспорта не сохраняются. Фото открываются по `APP_URL/media/{ключ}`: API перенаправляет на временную ссылку. Паспорта через этот адрес недоступны, их видит только админка. Когда кредит Trial/Free кончается, Railway закрывает доступ к бакетам, файлы при этом не удаляются.
- Эквайринг. `SMARTPAY_*`, `ALIF_*`, `DCNEXT_*`, `ESKHATA_*` оставить пустыми, пока нет боевых кабинетов. Вебхук `POST /api/v1/webhooks/payments/{provider}` проверяет подпись до разбора JSON. Пустой секрет означает отказ, не зачисление.
- FCM. Пока `PUSH_DRIVER=log`, пуши пишутся в stderr. Боевой режим, на все три сервиса: `PUSH_DRIVER=fcm`, `FCM_PROJECT_ID` и `FCM_CREDENTIALS_BASE64`. Значение — base64 всего JSON сервисного аккаунта, одна строка, без `data:` и без файла. `prepare-runtime.sh` на старте API и воркера декодирует его в `/tmp/fcm-credentials.json` и выставляет `FCM_CREDENTIALS` до `config:cache`. Права файла `0600`: он создаётся приватным **до** записи ключа, а не «после chmod», иначе ключ секунду лежит читаемым всеми. Неверный base64 или JSON без `private_key` роняет старт, а не молча пишет пуши в лог. Volume и копирование JSON в образ не использовать.
- Лендинг. После живого API на Vercel у `web_landing` ставится `NEXT_PUBLIC_API_URL=https://<домен-api-core>` без пути `/api/v1` и без слэша на конце: клиент сам добавляет `/api/v1`. `WEB_LANDING_URL` на Railway должен совпасть с origin этого сайта. Это отдельный деплой, не часть подъёма бэкенда.

## Лендинг: IP гостя и квоты (обязательно)

Гостевые эндпоинты без авторизации считают квоты по IP:

| Эндпоинт | Квота | Где считается |
|---|---|---|
| `POST /api/v1/leads` (заявки мастера) | 5 в сутки на IP + 3 в сутки на телефон | `MasterLeadController` (`master-lead:<ip>` + `master-lead:phone:<+992…>`) |
| `POST /api/v1/reports` (жалобы) | 10 в сутки на IP | `RateLimiter::for('reports')` в модуле Reviews |

Лендинг на Vercel ходит в API сам, server-to-server. Край прокси Railway подписывает адрес Vercel, а бэкенд доверяет только последнему адресу цепочки (`tests/Feature/Core/ClientIpResolutionTest.php`). Поэтому одного `X-Forwarded-For` от лендинга мало: квота получилась бы общей на весь сайт, 5 заявок и 10 жалоб в сутки на всех гостей.

IP гостя бэкенд принимает только вместе с общим секретом. Нужны две переменные:

| Где | Переменная | Значение |
|---|---|---|
| Railway, `api-core` | `SITE_API_KEY` | случайная строка от 32 символов |
| Vercel, `profi-tj-web` и `profi-tj-admin` | `SITE_API_KEY` | та же строка; тип Secret, без `NEXT_PUBLIC_` |
| Vercel, `profi-tj-web` | `NEXT_PUBLIC_TRUSTED_IP_HEADER` | `x-vercel-forwarded-for` |
| Vercel, `profi-tj-admin` | `TRUSTED_IP_HEADER` | `x-vercel-forwarded-for` |

Без `SITE_API_KEY` всё работает, но лимиты по IP остаются общими. Порядок не важен: пока ключ задан только с одной стороны, заголовки не действуют. С ключом сборка страниц сайта получает свой лимит `SITE_RATE_LIMIT` (600 в минуту) вместо общих 60.

Лендинг берёт IP только из заголовка платформы (последний элемент, если это цепочка) и проверяет его. Клиентский `X-Forwarded-For` не пересылается: иначе квоту обходили бы подменой адреса.

Дополнительно: `OTP_IP_DAILY_LIMIT` (суточный потолок отправок OTP с одного IP) и `OTP_SEND_RATE_LIMIT` считаются в бэкенде по IP того, кто дёрнул `POST /auth/send-otp`. Если этот запрос идёт из браузера гостя напрямую (не через лендинг), IP настоящий. Если через прокси без форварда — см. то же предупреждение.

## Прокси Railway и Filament

Проверено по коду, не по гайду.

Railway принимает HTTPS у клиента и в контейнер ходит по HTTP. Одного `OCTANE_HTTPS=true` мало, если Caddy уже выбросил `X-Forwarded-Proto`.

Три механизма уже стоят в репозитории:

1. `config/octane.php`, ключ `caddy.env`. Octane 2.25 в `StartFrankenPhpCommand` сам записывает `CADDY_GLOBAL_OPTIONS=auto_https disable_redirects` в окружение процесса и затирает переменную из панели. Массив `config('octane.caddy.env')` подмешивается последним, поэтому в Caddy уходит и `auto_https disable_redirects`, и `servers { trusted_proxies static private_ranges }`. До контейнера с публичного домена доходит только сеть Railway, её адреса частные.
2. `bootstrap/app.php`: `$middleware->trustProxies(at: '*')`. В Laravel 12 это доверие к `REMOTE_ADDR`, то есть к ближайшему hop. Уточнение: `$request->ip()` при этом возвращает последний недоверенный элемент `X-Forwarded-For` (Symfony `Request::normalizeAndFilterClientIps`), а не сам `REMOTE_ADDR`. Для лимитов это значит: не форвардить клиентский `X-Forwarded-For` из лендинга и не считать «IP» надёжным идентификатором пользователя. После Caddy этот hop несёт протокол `https`.
3. Тот же `OCTANE_HTTPS=true` читает `EnforceRequestScheme` в Octane 2.25: на каждый запрос `URL::forceScheme('https')` и `HTTPS=on`. В конфиге значение приводится к boolean, чтобы строка `"false"` не стала истиной.

Вместе это держит cookie сессии Filament и подпись Livewire (временная загрузка фото) на `https://` публичного домена. `APP_URL` должен быть `https://` этого домена, `SESSION_SECURE_COOKIE=true`, `SESSION_DOMAIN` не задан.

## Холодный старт базы

`docker/wait-for-backends.php` вызывается из `prepare-runtime.sh` до migrate, воркера и планировщика. Тридцать попыток с паузой 2 секунды: соединение PDO по `DB_URL` (`SELECT 1`) и `PING` Redis по `REDIS_URL`. Ошибка DNS `*.railway.internal` или `Connection refused` в эти минуты — повод ждать, не менять хост на `127.0.0.1`. После тридцати неудач процесс выходит с кодом 1, и `On Failure` поднимает контейнер снова.

В лог при неготовности пишется только шаг и тип ошибки: `backends not ready (3/30): postgres: PDOException (SQLSTATE 08006)`. Текст исключения PDO/Redis не печатается — в нём хост, порт, имя базы и пользователь, а лог Railway читают люди. Диагностировать конкретный хост по логу нельзя: сверяться с `DB_URL` / `REDIS_URL` в переменных Railway.

## Как понять, что сервис жив

- `api-core`: в логах нет ошибки migrate, далее FrankenPHP слушает порт. `GET /up` стабильно `200`. `GET /api/v1/catalog/cities` отдаёт города после сида.
- `api-core`, диагностика зависимостей: `GET /health` (вне `/api/v1`, без троттлинга) → `200 {"data":{"status":"ok","checks":{"database":"ok","cache":"ok","storage":"ok","queue":"ok","worker":"ok","scheduler":"ok"}}}`. `status: "degraded"` с кодом 503 = упала БД или кэш; `status: "degraded"` с кодом 200 и `storage: "fail"` = недоступно хранилище (сервис при этом работает, но файлы не сохраняются); `worker: "fail"` или `scheduler: "fail"` = процесс не отмечался больше 5 минут, смотреть его логи (первую минуту после первого деплоя это нормально). Детали падения — в логах по `request_id` из ответа.
- `queue-worker`: в логах `backends ready`, а `ps -o pid,args | grep queue:work` во вкладке Console показывает `--queue=high,default,low`. Строки с именами очередей в логах нет. Раз в час artisan выходит и скрипт тут же запускает его снова. Деплой при этом остаётся `Running`, а не `Completed`.
- `scheduler`: `schedule:work` пишет, что смотрит расписание. Раз в час в логах появляются `billing:refund-expired-bids`, `billing:reconcile-pending-invoices` и `billing:retry-webhook-events` (повтор принятых, но не обработанных вебхуков оплаты). Блокировка от параллельного запуска живёт 30 минут: если деплой убил планировщик посреди команды, она вернётся в расписание в тот же час. Раз в сутки — `push-deliveries:prune` (реестр доставок push), `orders:prune-idempotency-records` (записи идемпотентности) и `billing:prune-webhook-events` (обработанные события платёжных вебхуков) — они чистят служебные таблицы, иначе они растут бесконечно.
- Filament: `GET /admin` отдаёт страницу входа, не 500 и не 419. Отправка формы входа не должна отвечать `419 Page Expired`.

## Если старт упал

| Симптом в логах | Что сделать |
|---|---|
| `docker/FrankenPHP/Caddyfile: not found` на сборке | В коммите, который собирает Railway, всё ещё старый Dockerfile. Запушить версию без этой строки `COPY`. Свой Caddyfile не создавать. |
| `permission denied` на `/data/caddy` или `/config/caddy` | В Dockerfile нет `chown` этих каталогов перед `USER www-data`. Исправить файл и пересобрать. Volume на `/data` не вешать. |
| `Unable to prepare route [...] for serialization. Uses Closure` | В старт вернули `route:cache`. Убрать эту строку из `start-api.sh`. Замыкания лежат в `routes/api.php` (`/user`) и `routes/web.php` (`/`). |
| `type "geography" does not exist` | К API подключён Postgres без PostGIS, либо расширение не в той базе, куда смотрит `DB_URL`. Вернуться к шаблону PostGIS и `CREATE EXTENSION postgis` в этой базе. Повторить деплой `api-core`. |
| `Connection refused` к `127.0.0.1:5432` или `:6379` | В переменных остались хосты из `.env.example`. Задать `DB_URL` и `REDIS_URL` ссылками на сервисы. Свои `DB_HOST` / `REDIS_HOST` удалить. |
| Redis `NOAUTH` или `WRONGPASS` | Задана `REDIS_PASSWORD=null` или пароль отдельно от URL. Оставить только `REDIS_URL`. |
| `No application encryption key has been specified` | Пустой `APP_KEY` на этом сервисе. Ключ нужен и воркеру, и планировщику, тот же, что у API. |
| Healthcheck убил контейнер на первом деплое | Миграция не успела. Timeout проверки `/up` поднять до 300 секунд. Путь проверки — `/up`, не `/`. |
| Воркер через час в статусе `Completed`, очереди стоят | В коммите нет цикла в `start-worker.sh`, а Restart Policy = `On Failure`. Запушить скрипт с `while true`. Не ждать `Always` на Free: его там нет. |
| `419 Page Expired` или `403` на `/admin` и загрузке Filament | Caddy не доверяет прокси, либо снят `trustProxies`. Проверить `caddy.env` в `config/octane.php`, `trustProxies(at: '*')` в `bootstrap/app.php`, `OCTANE_HTTPS=true`, `APP_URL` с `https://`. `CADDY_GLOBAL_OPTIONS` в панели не задавать. |
| `backends not ready (30/30)` | За минуту не поднялись DNS или порты PostGIS/Redis. Сервисы базы должны быть healthy и в том же проекте. `DB_URL` / `REDIS_URL` — приватные ссылки, не `127.0.0.1`. В сообщении только тип ошибки (`postgres:` / `redis:`) — хост и порт в лог не пишутся, сверяться с переменными. |
| `FCM json is missing` или `not valid base64` | В `FCM_CREDENTIALS_BASE64` не весь JSON или попал префикс `data:`. Перекодировать файл: содержимое JSON → base64, одна строка. |
| Воркер молчит, а `POST` оплаты отвечает 200, деньги не на кошельке | `queue-worker` не запущен или у него другой Redis. Вебхук только сохраняет событие; зачисление делает `ProcessPaymentWebhookJob`. |
| SMS с кодами, зачисления и push о новых заказах стоят, а матчинг и личные push работают | Воркер старый или в Start Command своя команда `queue:work` без `--queue`: слушается только `default`. Выкатить `queue-worker` с `sh docker/start-worker.sh`. |
| Отклики отменённых заказов не возвращаются | Нет `scheduler`, либо у него не тот `DB_URL`. Команда сама по себе в API не тикает. |
| `curl: not found` в Docker HEALTHCHECK | На ответ Railway это не влияет, если его HTTP-проверка `/up` зелёная. Образ FrankenPHP обычно содержит `curl`. Отдельный пакет ставить только если падает сама проверка Railway. |
| `php artisan filament:assets` или `package:discover` падает на сборке без `.env` | Ключ на этапе сборки не запекается в runtime-конфиг. Если команда требует `APP_KEY` уже в `docker build`, добавить в Dockerfile перед `composer dump-autoload` временный `ENV APP_KEY=base64:...` из 32 байт. Боевой ключ по-прежнему только в переменных Railway: `config:cache` выполняется при старте и перезаписывает конфиг. |

После правки `Dockerfile` или скриптов нужен новый коммит в ветку, к которой подключён сервис. Redeploy старого коммита ту же ошибку повторит.
