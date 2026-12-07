# Аудит Profi TJ — отчёт о закрытии находок

**Дата:** 04.12.2026 · **Охват:** `php_backend/` (Laravel 12.75), `web_landing/` (Next.js 15.5.29), `admin-panel/` (Next.js 15.5.29), `app_flutter/` (Flutter 3.50.1)
**Предыдущий отчёт:** [`audit-report-2026-11-27.md`](audit-report-2026-11-27.md) — 9 Critical · 16 High · 33 Medium · 32 Low.
**Режим:** правка кода и тестов. Серверы, БД и очереди не поднимались, релиз мобильного приложения не собирался.

---

## 0. Резюме

Все находки волн 1–3 закрыты кодом и регрессионными тестами. Ключевые классы проблем:

| Класс | Что было | Статус |
|---|---|---|
| Деньги | welcome-бонус фармился; отклонённые отклики на завершённых заказах не возвращались; крон рефандил живые заказы; отмена в админке шла в обход сервиса | Закрыто |
| Утечка ПДн | мастер до обмена контактами получал `client_id` клиента и фото заказа; профиль мастера не обезличивался при удалении аккаунта | Закрыто |
| Лимиты | у API не было общего rate limit; OTP слался без счёта по IP; лид-заявки обходились подменой `X-Forwarded-For` | Закрыто |
| Контракт | GET менял состояние, списки не пагинировались, 403/422 выдавали оракулы существования, `per_page` расходился с документацией | Закрыто |
| Инфраструктура | `.dockerignore` отсутствовал, базовые образы по мутабельным тегам, CI без `permissions` и пинов, FCM-ключ в `/tmp` с правами по умолчанию | Закрыто |
| Веб | лендинг подменял реальные данные демо-анкетами, CSP без `script-src`, `next/image` падал на хостах вне allowlist | Закрыто |

**Проверки после волн 1–3:**

| Часть | Тесты | Сборка/анализ |
|---|---|---|
| `php_backend` | **597 passed** (SQLite `:memory:`) | — |
| `web_landing` | **155 passed** (17 файлов) | `npm run build` — 203 страницы, ISR 1 ч, `lint` чисто |
| `admin-panel` | **7 passed** | `npm run build` — 13 страниц |
| `app_flutter` | **162 passed** | `flutter analyze` — 0 errors, 0 warnings (67 info, из них 51 — депрекация `material.dart`) |

---

## 1. Волна 1 — Critical / High

| ID | Находка | Решение | Где |
|---|---|---|---|
| B-H1 | Уязвимая `laravel/framework` (CVE-2026-142612) | Обновлено до **v12.75.0**, констрейнт `^12.74` в `composer.json` | `composer.lock` |
| B-H2 | OTP-пампинг: нет счёта по IP | `RateLimiter::for('otp-send')` + `throttle:otp-send`; суточный лимит 20/сут по IP | `Auth/Services/OtpService.php`, `Auth/routes/api.php` |
| B-H3 | Обход IP-лимитов через `X-Forwarded-For` | Лендинг форвардит IP только из доверенного заголовка платформы; лимиты продублированы по номеру/телефону | `web_landing/src/lib/config.ts`, `api.ts`, `Specialist/MasterLeadController.php` |
| B-H4 | Мастеру отдавались `client_id` и фото заказа | `client_id`/`attachments` — только владельцу или после обмена контактами | `Orders/Http/Resources/OrderResource.php` |
| B-H5 | Отклонённые отклики на завершённых заказах не возвращались | Крон возвращает `rejected`-биды заказов в `completed` (контакты не открывались); `cancelled` — как раньше; живые заказы не трогаются | `Orders/Services/RefundExpiredBidsAction.php` |
| B-H6 | В API не было общего rate limit | `$middleware->throttleApi()` (60/мин) + лимитеры orders/chat-messages/wallet-topup/webhooks | `bootstrap/app.php`, `AppServiceProvider.php` |
| W-H1 | Лендинг отдавал вымышленных мастеров при сбое API | При заданном `NEXT_PUBLIC_API_URL` ошибка пробрасывается; demo — только без API | `web_landing/src/lib/api.ts` |
| W-H2 | `/api/leads`: доверие к заголовку, нет лимита тела | Тело ≤ 4 КБ (413), нормализованный payload, IP из доверенного заголовка | `web_landing/src/app/api/leads/route.ts` |

## 2. Волна 2 — Medium

| ID | Находка | Решение | Где |
|---|---|---|---|
| B-M1 | 500 вместо 404 на не-UUID | `Str::isUuid()`/`abort_unless` → 404 (404 у отзывов — по контракту 422) | `Specialist/*`, `Reviews/ReviewController.php` |
| B-M2 | Списки без пагинации; GET меняет состояние | `GET /chats` и `GET /orders/{id}/bids` — пагинация; отметка просмотра вынесена в `POST /orders/{id}/bids/viewed` | `Orders/OrderBidController.php`, `Chat/ChatService.php` |
| B-M3 | Рейтинг пересчитывался до коммита | `ReviewCreated implements ShouldDispatchAfterCommit`, dispatch вне транзакции | `Reviews/ReviewService.php` |
| B-M4 | Профиль мастера не обезличивался; `closeAccount` без маркера | Listener `AnonymizeSpecialistOnAccountDeleted`; маркер `account_closure` пишется **всегда**, даже при нулевом остатке | `Specialist/Listeners/`, `Billing/WalletService.php` |
| B-M5 | Нет ролей в админке | `users.role` (`client|specialist|moderator|admin`), `is_admin` выводится из роли; в Filament модератор — только чтение заказов/жалоб | `app/Enums/AdminRole.php`, `app/Filament/Support/` |
| B-M6 | `laravel/tinker` в `require` | Перенесён в `require-dev` | `composer.json` |
| B-M7 | `.dockerignore` не исключал `storage/**`, `*.sqlite` | Расширен; Dockerfile создаёт скелет каталогов `storage` перед `chown` | `.dockerignore`, `Dockerfile` |
| B-M8 | CI без `permissions`, actions на мутабельных тегах | `permissions: contents: read`, пины по SHA, `persist-credentials: false`, guard-шаг | `.github/workflows/ci.yml` |
| B-M9 | `SESSION_SECURE_COOKIE` без дефолта | `env('SESSION_SECURE_COOKIE', true)` | `config/session.php` |
| B-M10 | `OTP_FIXED_CODE` с дефолтом `'1111'` | Дефолт `null`; фиксированный код — только `local`/`testing` | `config/profi.php` |
| B-M11 | Расширение KYC-файла из имени клиента | Расширение по mime из whitelist | `Verification/PassportVerificationService.php` |
| B-M12 | Ложный `alternateLocale: tg_TJ`, «мёртвый» tg-словарь | `alternateLocale` пуст, `UI_LOCALE`/`OG_LOCALE` — единый источник | `web_landing/src/lib/i18n.ts`, `seo.ts` |
| W-M3 | CSP без `script-src`; тексты 5xx наружу; `bio=null` → 500 | Расширенный CSP, фиксированный текст для 5xx, null-safe `bio`, allowlist хостов для `next/image` | `web_landing/next.config.ts`, `src/lib/api.ts` |
| W-M4 | `/specialists/{id}` без UUID-валидации | Валидация UUID → `notFound()` | `web_landing/src/lib/api.ts` |
| W-M5 | `NEXT_PUBLIC_TELEGRAM_URL` без проверки схемы; сырые `<img>` | Whitelist `https://t.me|telegram.me`, `next/image` + allowlist, UUID в `href`/sitemap | `web_landing/src/lib/config.ts` |
| W-M6 | Статичный sitemap, до 12 последовательных запросов | `revalidate = 3600`, кэш каталога 60 с | `web_landing/src/app/sitemap.ts` |
| A-M1 | `admin-panel` — прототип без серверного контроля | README «не деплоить», демо-коды убраны из UI, заглушка в production-сборке | `admin-panel/` |
| A-M2 | У `admin-panel` нет HSTS | HSTS добавлен (без `preload`) | `admin-panel/next.config.ts` |

## 3. Волна 3 — Low

| ID | Находка | Решение |
|---|---|---|
| B-L1 | 403 как оракул существования | «Не владелец» → **404** в 7 местах (услуга, фото, чат, список откликов, отметка просмотра, `assertOwner` в choose/complete/cancel). 403 остался там, где это права по роли/статусу |
| B-L2 | `POST /reports` как оракул существования | Валидный UUID без объекта → 404 `{"message": "Объект жалобы не найден."}`; невалидный формат → 422; гость получает тот же ответ |
| B-L3 | Карантин вебхуков без TTL и лимита строк | `WebhookQuarantinePruner`: TTL 168 ч, потолок 1000 строк, очистка вне транзакций и не роняет обработку платежа |
| B-L4 | `GET /user` вне контракта | Не удалён (нужен клиентам), **задокументирован** как алиас `GET /auth/me` |
| B-L5 | Расхождения с контрактом | `per_page` = 20 везде (было 15 у отзывов и 30 у сообщений); форма `wallet.transactions` зафиксирована тестом и описана в контракте; `Idempotency-Key` уникален **в паре с операцией** (`orders.bid` / `orders.open-contact`) |
| B-L6 | Платный отклик на «невидимый» заказ | `assertCanBid` сверяет категории мастера (единый helper `matchingCategoryIds`) → 422 `errors.order`, деньги не списываются |
| B-L7 | `PATCH /auth/*` без лимита | `throttle:auth-update`, 20/мин на пользователя |
| B-L8 | Listener'ы `AccountDeleted` не идемпотентны | Повторное удаление — честный no-op без потери данных; закрыто регрессионными тестами всех модулей |
| W-L1 | Нет `og:image` на главной и `/master` | `buildStaticMetadata()` + `og_image.png` (1024×1024) на главной, `/master`, `/report` |
| W-L2 | Обещанная кнопка «Пожаловаться» отсутствует | Гостевая форма `/report?type=user&id=<uuid>` → Route Handler `/api/report` → `POST /api/v1/reports`; лимит 5/10 мин, honeypot, лимит тела 16 КБ |
| W-L3 | HSTS с `preload` | `preload` убран (токен почти неотзываем), `max-age`/`includeSubDomains` сохранены |
| W-L4 | Пагинация молча обрезалась на 200 | Догрузка до `meta.last_page` (до 20 страниц) + явный признак усечения `truncated` и плашка в UI |
| W-L5 | Год в футере запекался в статику | Клиентский компонент `CurrentYear` (без SSR-mismatch) |
| W-L6 | Мутабельные теги образов; нет `APP_ENV` у воркера/планировщика | Digest-пины `dunglas/frankenphp` и `composer:2`; `APP_ENV=production`/`APP_DEBUG=false` в `start-worker.sh` и `start-scheduler.sh` |
| W-L7 | FCM-ключ в `/tmp` с правами по умолчанию; утечка реквизитов БД в лог | Права 0600 **до** записи + fail-closed проверка; в лог — только класс и код ошибки, без хоста/порта/пароля |
| W-L8 | `react`/`react-dom` 19.1.0 ниже 19.1.5 | Обновлено до `^19.3.1` в обоих веб-пакетах, `next` оставлен 15.5.29 |
| W-L9 | Расхождения dev-зависимостей веб-пакетов | Версии vitest/testing-library/jsdom и прочих dev-пакетов выровнены |

## 4. Что осталось (долг, осознанно)

Обновление 07.12.2026: пункты 1, 2 и 7 закрыты в коде. Приветственные 100 сомони отменены и в roadmap запрещены — не возвращать `creditWelcomeBonus` и выдачу бонуса из админки.

1. **Локальные админки и модерация.** Закрыто: телефон заказчика и адрес заказа в карточке Filament видит только `admin`.
2. **`profi:make-admin`.** Закрыто: `profi:make-admin {phone} {--role=admin|moderator}`.
3. **Raw SQL `UPDATE users SET is_admin = 1`** больше не выдаёт прав (флаг выводится из роли) — использовать `role`.
4. **Квота гостевых жалоб на IP в бэкенде (10/сут)** общая для всего сайта, если лендинг не передаёт IP: обязательно задать `NEXT_PUBLIC_TRUSTED_IP_HEADER` на Vercel.
5. **Счётчик жалоб на лендинге — в памяти процесса:** при нескольких инстансах счётчики свои; для боевого режима нужен общий счётчик (Redis).
6. **Форматы вебхуков Smartpay/Alif/DC Next/Эсхата** — адаптеры-шаблоны. Пока `PAYMENTS_MODE=template` (дефолт), пополнение и вебхук отвечают 503 и деньги не двигают. `live` — только после сверки с документацией банка.
7. **Локализация Laravel-сообщений.** Закрыто для русского: `php_backend/lang/ru`. API всегда на `ru`, заголовок `Accept-Language: tg` тексты валидации не переключает.
8. **`GET /orders/{id}/bids` в мобильном клиенте:** отметка «просмотрено» теперь отдельный `POST`; если запрос не прошёл (оффлайн), мастер не увидит «клиент просмотрел» до следующего открытия заказа клиентом — на деньги и лимиты не влияет.

## 5. Чек-лист интегратора

1. `php artisan migrate` на боевой БД: `users.role` (+ backfill `is_admin → admin`), `idempotency_records.operation` (nullable, без backfill).
2. Env на Railway: `API_RATE_LIMIT`, `OTP_SEND_RATE_LIMIT`, `OTP_IP_DAILY_LIMIT`, `ORDERS_RATE_LIMIT`, `CHAT_MESSAGES_RATE_LIMIT`, `WALLET_TOPUP_RATE_LIMIT`, `WEBHOOKS_RATE_LIMIT`, `AUTH_UPDATE_RATE_LIMIT`, `PAYMENTS_WEBHOOK_QUARANTINE_TTL_HOURS`, `PAYMENTS_WEBHOOK_QUARANTINE_MAX_ROWS`, `PAYMENTS_MODE=template` (не ставить `live`, пока адаптер не сверен с банком).
3. Env на Vercel (лендинг): `NEXT_PUBLIC_API_URL`, `NEXT_PUBLIC_TRUSTED_IP_HEADER=x-vercel-forwarded-for`.
4. `OTP_FIXED_CODE` в production **не задавать**; `SESSION_SECURE_COOKIE=true` (дефолт), для локальной разработки по HTTP — `false` в локальном `.env`.
5. Сборка образа требует BuildKit (`docker buildx build`) — строка `COPY --from=composer:2@sha256:…` не собирается legacy-билдером.
6. `php artisan migrate` подхватит уже существующую nullable-колонку `users.phone`. Удалённый аккаунт хранит `phone = null`.
