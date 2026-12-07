# Технический Roadmap и Архитектурная Спецификация (Для ИИ-агентов Claude Code & Antigravity)

**Проект:** Маркетплейс поиска специалистов и мастеров в Таджикистане (аналог [Profi.ru](https://profi.ru/)).  
**Ведущий разработчик / Архитектор (CTO):** Фарзод.  
**Назначение файла:** Положите этот файл в корень репозитория как `CLAUDE.md` или `ROADMAP.md`. Он содержит все архитектурные правила, схему базы данных, инфраструктурные настройки и пошаговый план разработки для ИИ-агентов.

---

## 1. Глобальные архитектурные правила (Strict Rules for AI Agents)

При генерации любого кода в рамках этого проекта ИИ-агент обязан строго соблюдать следующие правила:

1. **Архитектура Модульного Монолита (Modular Monolith):**
   - Весь бэкенд-код разделяется на независимые доменные модули внутри `app/Modules/` (`Auth`, `Catalog`, `Specialist`, `Orders`, `Billing`, `Chat`, `Verification`).
   - Прямые кросс-модульные запросы в БД запрещены: взаимодействие между модулями идет через сервисные контракты (Interfaces), DTO и события (Laravel Events / Jobs). Это гарантирует, что при росте нагрузки любой модуль (например, `Chat` или гео-матчинг) можно будет вынести в отдельный микросервис на **Go (Golang)** за 1–2 дня без переписывания ядра.
2. **Первичные ключи — только `UUID v7` (`HasUuids`):**
   - Никаких автоинкрементных `BIGINT` (`1, 2, 3...`) в публичных таблицах. Используем упорядоченные по времени `UUID v7` для защиты от парсинга базы конкурентами и готовности к шардированию PostgreSQL.
3. **Неизменяемый финансовый леджер (Immutable Wallet Ledger):**
   - Категорически запрещено менять баланс мастера простым `UPDATE users SET balance = balance - X`.
   - Любое движение средств (пополнение через эквайринг, списание за отклик на заказ, возврат за неотвеченный отклик, списание остатка при удалении аккаунта) записывается отдельной строкой в таблицу `wallet_transactions` внутри транзакции БД с блокировкой строки (`SELECT ... FOR UPDATE` / `lockForUpdate()`). Welcome-бонус при регистрации не начисляется (решение 2026-12-02: фармился циклом «удалить аккаунт → зарегистрироваться»).
4. **Единое клиентское приложение (Single App, Dual Role):**
   - Мобильное приложение на **Flutter** — единое для заказчика и специалиста с мгновенным переключением режима в профиле (`active_role: client | specialist`). Никаких двух отдельных сборок для сторов.
5. **Безопасность персональных данных и хранилище (Cloudflare R2 / S3):**
   - Никакие загруженные пользователем файлы не хранятся на локальном диске контейнера [Railway](https://railway.com/).
   - Используются два бакета в S3-совместимом хранилище (Cloudflare R2):
     - `public-media`: аватарки, портфолио работ, иконки категорий, фото проблем от заказчиков.
     - `private-kyc`: фото паспортов РТ и селфи мастеров для верификации (доступ строго из админ-панели через временные подписанные ссылки `Storage::disk('private_kyc')->temporaryUrl($path, now()->addMinutes(5))` в соответствии с требованиями [Указа Президента РТ №23310 «О защите персональных данных»](http://portali-huquqi.tj/publicadliya/view_qonunhoview.php?showdetail=&asosi_id=23310)).
6. **Локализация (RU / TJ) с первого дня:**
   - Все названия категорий, специализаций, системных статусов и пуш-уведомлений хранятся в БД в виде JSONB или колонок `name_ru` и `name_tg` (таджикский и русский языки).
7. **Готовность к модерации App Store и Google Play:**
   - Обязателен **Гостевой режим (Guest Mode)**: просмотр каталога категорий, анкет специалистов и создание черновика заявки доступны **без авторизации**. Ввод номера телефона запрашивается только в момент публикации заявки или отправки отклика.
   - Обязательны эндпоинты `DELETE /api/v1/auth/account` (полное удаление/анонимизация аккаунта по Guideline 5.1.1) и `POST /api/v1/reports` (жалоба на профиль/заказ/отзыв для UGC-модерации по Guideline 1.2).

---

## 2. Целевой технический стек и инфраструктура

| Слой системы | Технология и стек | Где хостится | Роль в архитектуре |
| :--- | :--- | :--- | :--- |
| **Core Backend & API** | PHP 8.4 + Laravel 12/13 + **[Laravel Octane](https://laravel.com/framework/docs/octane) (FrankenPHP)** | [Railway](https://railway.com/deploy/laravel-blade-postgresql-redis) (Docker) | Держит фреймворк в RAM, выдает 2500+ RPS с задержкой ~10–14 мс ([Deploynix Benchmark](https://deploynix.io/blog/php-fpm-vs-laravel-octane-on-deploynix-real-world-performance-comparison)). |
| **Админ-панель** | **FilamentPHP v3** (внутри монолита Laravel) | [Railway](https://railway.com/) (`admin.domain.tj`) | Модерация паспортов мастеров, управление деревом категорий, биллинг, споры, бонусы. |
| **База данных** | **[PostgreSQL 16+](https://docs.railway.com/databases/postgresql)** + расширение **PostGIS** | [Railway](https://docs.railway.com/databases/postgresql) | Транзакционное ядро, полнотекстовый поиск, гео-поиск мастеров в радиусе N км по координатам. |
| **Кэш и Очереди** | **[Redis 7+](https://docs.railway.com/databases/redis)** + Laravel Queue Worker + Laravel Reverb | [Railway](https://docs.railway.com/databases/redis) | Асинхронная отправка SMS/Telegram OTP, FCM пушей, обработка вебхуков оплаты, Rate Limiting. |
| **Web & SEO-каталог** | **Next.js 15 (App Router, TypeScript, Tailwind CSS)** | Vercel (Edge CDN) | SSR-генерация посадочных страниц («Сантехник в Душанбе», «Репетитор в Худжанде») для трафика из Google/Яндекс. |
| **Мобильное приложение** | **Flutter** (Clean Architecture, BLoC, `go_router`, `dio`, `freezed`) | App Store & Google Play | Единое приложение iOS/Android с переключением роли Клиент ↔ Специалист, офлайн-кэшем и сжатием фото. |
| **Авторизация и Уведомления** | **Telegram Gateway API** (основной) + **[OsonSMS](http://osonsms.com/)** (fallback) + **Firebase FCM** | Внешние API | Каскадная отправка OTP: сначала дешевый/бесплатный код в Telegram, при отсутствии — SMS по РТ. |
| **Платежные шлюзы** | **[Smartpay](https://smartpay.tj/)** / **[Alif Business](https://alif.tj/ru/business/acquiring)** / **[DC Next](https://dcnext-ecom.dc.tj/)** / **[Эсхата](https://www.eskhata.com/business/eskhata-merchant/)** | Внешние API (WebView) | Пополнение баланса мастера (Pay-per-lead) и покупка абонементов через внешнюю платежную страницу банка. |

---

## 3. Структура репозиториев и папок

Рекомендуется использовать монорепозиторий (или 3 связанных репозитория) со следующей структурой бэкенда:

```text
profi-tj-backend/
├── app/
│   ├── Modules/
│   │   ├── Auth/           # OTP (Telegram + OsonSMS), JWT/Sanctum токены, управление ролями
│   │   ├── Catalog/        # Дерево категорий, подкатегорий, теги услуг, города и районы РТ
│   │   ├── Specialist/     # Анкета мастера, портфолио, прайс-лист, график, гео-зона выезда
│   │   ├── Verification/   # KYC: загрузка фото паспорта в private S3, статусы проверки
│   │   ├── Orders/         # Заявки клиентов, лента заказов, платные отклики мастеров (Bids)
│   │   ├── Billing/        # Кошелек (Ledger), тарифы за отклик, интеграция Smartpay/Alif/DC
│   │   ├── Chat/           # Обмен сообщениями и открытие номера телефона после отклика
│   │   └── Reviews/        # Отзывы по завершенным заказам, пересчет рейтинга, жалобы (UGC)
│   └── Filament/           # Ресурсы админ-панели (Users, Verifications, Categories, Transactions)
├── config/
├── database/migrations/
├── docker/
│   └── FrankenPHP/         # Конфигурация Caddyfile и воркеров Octane для Railway
├── Dockerfile
└── CLAUDE.md               # Этот файл спецификации
```

---

## 4. Полная схема базы данных (PostgreSQL + PostGIS)

Ниже приведена точная структура ключевых таблиц, которую нужно сгенерировать в миграциях на **Этапе 1**:

### 4.1. Пользователи и профили (`users`, `specialist_profiles`, `verifications`)
- **`users`**:
  - `id` (`UUID`, PK)
  - `phone` (`VARCHAR(20)`, unique, индекс — формат `+992XXXXXXXXX`)
  - `name` (`VARCHAR(120)`)
  - `avatar_url` (`TEXT`, nullable)
  - `city_id` (`UUID`, FK -> `cities.id`)
  - `active_role` (`VARCHAR(20)` — `'client'` или `'specialist'`, default `'client'`)
  - `is_specialist_activated` (`BOOLEAN`, default `false`)
  - `locale` (`VARCHAR(5)` — `'ru'` или `'tg'`, default `'ru'`)
  - `fcm_token` (`TEXT`, nullable)
  - `status` (`VARCHAR(20)` — `'active'`, `'blocked'`, `'deleted'`)
  - `timestamps`, `softDeletes`
- **`specialist_profiles`**:
  - `user_id` (`UUID`, PK, FK -> `users.id`)
  - `bio` (`TEXT` — описание опыта мастера)
  - `experience_years` (`SMALLINT`, default `0`)
  - `is_verified_passport` (`BOOLEAN`, default `false` — бейдж «Паспорт проверен»)
  - `rating_avg` (`DECIMAL(3,2)`, default `0.00`, индекс)
  - `reviews_count` (`INTEGER`, default `0`)
  - `completed_orders_count` (`INTEGER`, default `0`)
  - `base_location` (`GEOGRAPHY(POINT, 4326)`, nullable — базовая точка мастера в Душанбе/Худжанде)
  - `service_radius_km` (`SMALLINT`, default `15`)
  - `is_available` (`BOOLEAN`, default `true`)
- **`passport_verifications`** (только для админки и приватного S3):
  - `id` (`UUID`, PK)
  - `user_id` (`UUID`, FK -> `users.id`)
  - `passport_front_s3_key` (`TEXT`), `passport_selfie_s3_key` (`TEXT`)
  - `status` (`VARCHAR(20)` — `'pending'`, `'approved'`, `'rejected'`)
  - `rejection_reason` (`TEXT`, nullable)
  - `reviewed_by` (`UUID`, nullable, FK -> `users.id`)
  - `reviewed_at` (`TIMESTAMP`, nullable)

### 4.2. География и Каталог услуг (`cities`, `districts`, `categories`, `specialist_services`)
- **`cities`**: `id` (`UUID`), `slug` (`dushanbe`, `khujand`, `bokhtar`, `kulob`), `name_ru`, `name_tg`, `center_lat`, `center_lng`, `is_active`.
- **`districts`**: `id` (`UUID`), `city_id` (`UUID`), `name_ru` (например, «Сино», «Фирдавси», «Шохмансур», «И. Сомони», «103 мкр»), `name_tg`.
- **`categories`**:
  - `id` (`UUID`, PK)
  - `parent_id` (`UUID`, nullable, FK -> `categories.id`, индекс)
  - `slug` (`VARCHAR(120)`, unique — для SEO URL на Next.js)
  - `name_ru` (`VARCHAR(150)`), `name_tg` (`VARCHAR(150)`)
  - `icon_svg` (`TEXT`, nullable)
  - `lead_price_tjs` (`DECIMAL(8,2)` — стоимость отклика для мастера в сомони, например `5.00`)
  - `contact_open_price_tjs` (`DECIMAL(8,2)` — стоимость прямого открытия контакта)
  - `sort_order` (`INTEGER`, default `0`), `is_active` (`BOOLEAN`, default `true`)
- **`specialist_services`** (связка мастера с подкатегориями и его ценами):
  - `id` (`UUID`, PK), `user_id` (`UUID`, FK), `category_id` (`UUID`, FK)
  - `price_from_tjs` (`DECIMAL(10,2)`), `price_unit` (`VARCHAR(30)` — `'project'`, `'hour'`, `'m2'`, `'item'`)
  - `comment` (`VARCHAR(255)`, nullable)

### 4.3. Заказы и Отклики (`orders`, `order_attachments`, `order_bids`)
- **`orders`**:
  - `id` (`UUID`, PK)
  - `client_id` (`UUID`, FK -> `users.id`, индекс)
  - `category_id` (`UUID`, FK -> `categories.id`, индекс)
  - `city_id` (`UUID`, FK -> `cities.id`), `district_id` (`UUID`, nullable, FK -> `districts.id`)
  - `title` (`VARCHAR(200)` — например, «Установить кондиционер Gree 12-ку»)
  - `description` (`TEXT`)
  - `budget_tjs` (`DECIMAL(10,2)`, nullable — желаемый бюджет клиента или «договорная»)
  - `address_text` (`VARCHAR(255)`), `location` (`GEOGRAPHY(POINT, 4326)`, nullable)
  - `desired_date` (`TIMESTAMP`, nullable), `urgency` (`VARCHAR(20)` — `'urgent'`, `'today'`, `'flexible'`)
  - `status` (`VARCHAR(25)` — `'published'`, `'in_progress'`, `'completed'`, `'cancelled'`, индекс)
  - `chosen_specialist_id` (`UUID`, nullable, FK -> `users.id`)
  - `bids_count` (`SMALLINT`, default `0`)
  - `timestamps`
- **`order_bids`** (отклики мастеров на заказ):
  - `id` (`UUID`, PK)
  - `order_id` (`UUID`, FK -> `orders.id`), `specialist_id` (`UUID`, FK -> `users.id`)
  - `proposed_price_tjs` (`DECIMAL(10,2)`, nullable)
  - `message` (`TEXT` — комментарий мастера к отклику)
  - `paid_amount_tjs` (`DECIMAL(8,2)` — сколько списано с баланса мастера за этот отклик)
  - `wallet_transaction_id` (`UUID`, nullable, FK -> `wallet_transactions.id`)
  - `status` (`VARCHAR(25)` — `'sent'`, `'viewed_by_client'`, `'contacts_exchanged'`, `'accepted'`, `'rejected'`, `'refunded'`)
  - `UNIQUE(order_id, specialist_id)`

### 4.4. Биллинг и Кошелек (`wallets`, `wallet_transactions`, `payment_invoices`)
- **`wallets`**:
  - `user_id` (`UUID`, PK, FK -> `users.id`)
  - `balance_tjs` (`DECIMAL(10,2)`, default `0.00` — основной баланс в сомони)
  - `bonus_balance_tjs` (`DECIMAL(10,2)`, default `0.00`). Колонка ledger остаётся: если на бонусном балансе уже есть средства, они списываются первыми. **Приветственный бонус 100 сомони, реферальные начисления и ручная выдача бонуса из админки отменены и не реализуются.** Не добавлять `creditWelcomeBonus` / `bonus_grant`.
  - `updated_at` (`TIMESTAMP`)
- **`wallet_transactions`** (неизменяемый журнал операций — Ledger):
  - `id` (`UUID`, PK)
  - `user_id` (`UUID`, FK -> `users.id`, индекс)
  - `type` (`VARCHAR(30)` — `'topup'`, `'bid_charge'`, `'bid_refund'`, `'vip_boost'`, `'subscription'`, `'account_closure'`)
  - `amount_tjs` (`DECIMAL(10,2)` — положительное для начислений, отрицательное для списаний)
  - `balance_type` (`VARCHAR(15)` — `'real'` или `'bonus'`)
  - `balance_after_tjs` (`DECIMAL(10,2)`)
  - `reference_type` (`VARCHAR(50)`), `reference_id` (`UUID`, nullable — ID отклика или инвойса)
  - `description` (`VARCHAR(255)`)
  - `created_at` (`TIMESTAMP`)

---

## 5. Пошаговый Roadmap разработки (Спринты для работы вечером с ИИ-агентом)

Каждый этап разбит на вечерние сессии по **2–3 часа**. Просто копируй промпт этапа в Claude Code или Antigravity и проверяй результат.

---

### Спринт 1 (Вечера 1–3): Инициализация ядра, БД, Docker и Railway
**Цель:** Поднять репозиторий, настроить Laravel 12/13 + Octane (FrankenPHP), накатить миграции с `UUID v7` и задеплоить скелет на [Railway](https://railway.com/).

- [ ] **Сессия 1.1 — Создание проекта и структуры модулей:**
  - Инициализировать Laravel проект, установить `laravel/octane` (драйвер `frankenphp`), `laravel/sanctum`, `filament/filament`, `spatie/laravel-data`.
  - Создать структуру папок `app/Modules/{Auth,Catalog,Specialist,Verification,Orders,Billing,Chat,Reviews}`.
- [ ] **Сессия 1.2 — Миграции и Сидеры под Таджикистан:**
  - Написать все миграции из Раздела 4 с поддержкой `UUID v7`.
  - Создать `TajikistanCatalogSeeder`: города (Душанбе, Худжанд, Бохтар, Куляб, Канибадам, Истаравшан), районы Душанбе (И. Сомони, Сино, Фирдавси, Шохмансур) и 5 стартовых категорий (Сантехника и электрика, Ремонт бытовой техники и кондиционеров, Клининг, Мелкий бытовой ремонт «Усто на час», Репетиторы и автоинструкторы) на русском и таджикском языках.
- [ ] **Сессия 1.3 — Dockerfile и деплой на Railway:**
  - Собрать `Dockerfile` на базе `dunglas/frankenphp:php8.4-alpine`.
  - Поднять в проекте [Railway](https://railway.com/) 4 сервиса: `api-core`, `queue-worker`, `PostgreSQL`, `Redis`.

**Готовый промпт для старта сегодня вечером (скопируй в Claude Code):**
```text
Прочитай файл DEVELOPMENT_ROADMAP.md. Мы начинаем Спринт 1 (Сессии 1.1 и 1.2).
1. Создай модульную структуру папок в app/Modules/ (Auth, Catalog, Specialist, Verification, Orders, Billing, Chat, Reviews).
2. Напиши полные миграции PostgreSQL (с UUID первичными ключами) и Eloquent-модели для таблиц: cities, districts, categories, users, specialist_profiles, passport_verifications, specialist_services, orders, order_bids, wallets, wallet_transactions.
3. Напиши DatabaseSeeder (TajikistanCatalogSeeder), который заполняет основные города Таджикистана, районы Душанбе и 5 стартовых категорий с подкатегориями на русском (name_ru) и таджикском (name_tg) языках со стоимостью отклика (lead_price_tjs от 3 до 10 сомони).
```

---

### Спринт 2 (Вечера 4–6): Авторизация (Telegram + SMS) и Админ-панель FilamentPHP
**Цель:** Сделать каскадный вход по номеру `+992` и дать готовую админку для модерации анкет и категорий.

- [ ] **Сессия 2.1 — Модуль `Auth` (Каскадный OTP):**
  - Эндпоинт `POST /api/v1/auth/send-otp`: валидация номера `+992XXXXXXXXX`, защита через Redis Rate Limiter (не чаще 1 раза в 60 секунд и 5 раз в сутки с одного IP/номера).
  - Паттерн `OtpSenderInterface`: сначала попытка доставки кода через **Telegram Gateway API**, при неудаче — отправка через локальный шлюз [OsonSMS](http://osonsms.com/) в фоновой очереди `SendOtpJob`. В `local`/`staging` окружении код фиксированный `1111` для удобства тестов.
  - Эндпоинт `POST /api/v1/auth/verify-otp`: проверка кода, создание пользователя и пустого кошелька `wallets`, выдача Sanctum-токена. Активация профиля мастера денег не начисляет. Приветственные 100 сомони не выдаются ни при регистрации, ни при активации, ни из админки.
- [ ] **Сессия 2.2 — Админ-панель на FilamentPHP v3:**
  - Сгенерировать ресурсы для `Categories`, `Users`, `PassportVerifications`, `Orders`, `WalletTransactions`.
  - Настроить дашборд с виджетами: новые заявки на проверку паспорта, количество опубликованных заказов за сегодня, сумма пополнений.
  - Реализовать в `PassportVerificationResource` просмотр фото паспорта из приватного S3-бакета через временный URL и кнопки «Одобрить» (ставит `is_verified_passport = true` и шлет пуш мастеру) / «Отклонить с указанием причины».

---

### Спринт 3 (Вечера 7–10): Бизнес-ядро — Заказы, Отклики и Биллинг (Ledger)
**Цель:** Реализовать механику [Profi.ru](https://profi.ru/) — публикацию заказа клиентом, ленту подходящих заказов для мастера и безопасное списание баланса за отклик.

- [ ] **Сессия 3.1 — Модуль `Billing` (`WalletService`):**
  - Реализовать атомарный метод `chargeForBid(User $specialist, Order $order)`:
    1. Открывает `DB::transaction()`.
    2. Блокирует кошелек `Wallet::where('user_id', $id)->lockForUpdate()->first()`.
    3. Сначала проверяет `bonus_balance_tjs`: если хватает — списывает оттуда, иначе списывает с `balance_tjs` (если не хватает — выбрасывает `InsufficientBalanceException` с HTTP 402).
    4. Записывает строку в `wallet_transactions` и возвращает `WalletTransaction`.
  - Реализовать метод `refundBid(OrderBid $bid)`: если клиент отменил заказ и не открыл контакты мастера в течение 48 часов, сумма отклика автоматически возвращается мастеру крон-задачей.
- [ ] **Сессия 3.2 — Модуль `Orders` и Гео-подбор:**
  - `POST /api/v1/orders` — создание заказа клиентом (с прикреплением до 5 фото проблемы в `public-media`).
  - Событие `OrderPublished`: фоновый воркер находит всех активных мастеров по `category_id` и `city_id` и отправляет им Push-уведомление: *«Новый заказ в категории [Категория]: [Заголовок], бюджет [Сумма] сомони»*.
  - `POST /api/v1/orders/{id}/bids` — отклик мастера (вызывает `WalletService::chargeForBid`, создает `OrderBid`, открывает чат с клиентом и отправляет пуш клиенту).
- [ ] **Сессия 3.3 — Подключение эквайринга ([Smartpay](https://smartpay.tj/) / [Alif](https://alif.tj/ru/business/acquiring)):**
  - `POST /api/v1/wallet/topup` — создает запись в `payment_invoices` и возвращает `checkout_url` платежного шлюза для открытия во встроенном браузере.
  - `POST /api/v1/webhooks/payments/{provider}` — проверка криптографической подписи (HMAC), идемпотентное зачисление средств через `WalletService::creditTopup()`.

---

### Спринт 4 (Вечера 11–14): Web-платформа и SEO-лендинг на Next.js (Vercel)
**Цель:** Поднять быстрый сайт на Vercel для органического трафика из поисковиков и сбора первых мастеров до выхода мобильных приложений.

- [ ] **Сессия 4.1 — Главная страница и Промо-регистрация мастеров:**
  - Поисковая строка с автокомплитом услуг («Например: починить стиральную машину, репетитор по математике»).
  - Промо-экран для мастеров («Станьте проверенным усто в Душанбе») с веб-формой быстрой подачи анкеты.
- [ ] **Сессия 4.2 — Динамические SEO-страницы (`/[city]/[categorySlug]`):**
  - SSR-рендеринг страниц вида `/dushanbe/santekhniki`, `/khujand/konditsionery` с динамическими `title`, `description`, микроразметкой `Schema.org` и списком топ-анкет верифицированных мастеров с реальными отзывами.

---

### Спринт 5 (Вечера 15–22): Мобильное приложение на Flutter (iOS & Android)
**Цель:** Собрать единое кроссплатформенное приложение (Clean Architecture + BLoC) с переключением роли Клиент ↔ Специалист.

- [x] **Сессия 5.1 — Скелет приложения, Дизайн-система и Гостевой режим:**
  - Настройка `dio` (интерцепторы токенов и обработка ошибок), `go_router`, локализация `ru` / `tg`, светлая и темная темы.
  - Нижняя навигация (4 вкладки), которая меняется в зависимости от `active_role`:
    - **Режим Заказчика:** `Поиск / Категории` • `Мои заказы` • `Чаты` • `Профиль`.
    - **Режим Специалиста:** `Лента заказов` • `Мои отклики` • `Кошелек` • `Анкета / Профиль`.
  - Дизайн-система: чистый Material 3 (`ColorScheme.fromSeed` + тональные поверхности), Cupertino-переходы на iOS, хаптик на навигации. Экран входа: бренд-герой, телефон +992, PIN из 4 цифр с авто-отправкой, повтор кода 60 с, смена номера.
- [x] **Сессия 5.2 — Флоу Заказчика:**
  - Экран создания заказа за 3 шага (выбор категории -> описание + фото с автоматическим сжатием через `flutter_image_compress` до 300 КБ -> выбор района и времени).
  - Экран деталей заказа со списком откликнувшихся мастеров (бейджи «Паспорт проверен», рейтинг, примеры работ, кнопка «Позвонить» / «Написать» и «Выбрать мастера»).
- [x] **Сессия 5.3 — Флоу Специалиста («Усто») и Кошелек:**
  - Лента новых заказов с фильтрами по категориям и районам.
  - Модальное окно отправки отклика (показывает стоимость отклика, например «Спишется 5 сомони с бонусного баланса», поле для цены и комментария).
  - Экран верификации паспорта (камера -> фото паспорта и селфи -> отправка в API) и экран пополнения баланса через `url_launcher` / `in_app_webview`.
- [ ] **Сессия 5.4 — Чек-лист перед отправкой в App Store и Google Play:**
  - [x] Проверить работу всех экранов каталога **без входа в аккаунт** (Guest Mode для ревьюеров Apple).
  - [x] Добавить кнопку «Удалить аккаунт» в Настройках профиля и кнопку «Пожаловаться» на экране заказа и профиля мастера.
  - [ ] Собрать релизные билды (`flutter build ipa` и `flutter build appbundle`) и выгрузить в TestFlight и Google Play Console.
  - [ ] Push-уведомления (FCM/APNs): новый отклик, открытие контактов, сообщение в чате.
  - [x] Офлайн-кэш каталога и ленты (последние данные при отсутствии сети).

---

## 6. Готовый `Dockerfile` для деплоя Laravel Octane на Railway

Фрагмент ниже — черновик спринта 1. Рабочий файл уже лежит в `php_backend/Dockerfile`,
старт — в `php_backend/docker/start-api.sh`, `start-worker.sh`, `start-scheduler.sh`.
Сборка на Railway описана в [docs/railway-backend.md](docs/railway-backend.md).
Этот блок не копировать: в нём нет планировщика, `route:cache` падает на замыканиях
в `routes/api.php` и `routes/web.php`, а `docker/FrankenPHP/Caddyfile` в репозитории нет.

```dockerfile
FROM dunglas/frankenphp:1-php8.4-alpine

# Установка системных зависимостей и расширений PHP для PostgreSQL, Redis, GD/Intl и Octane
RUN install-php-extensions \
    pdo_pgsql \
    pgsql \
    redis \
    intl \
    gd \
    zip \
    pcntl \
    opcache \
    bcmath

# Установка Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /app

# Кэширование слоев зависимостей
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist

# Копирование исходного кода проекта
COPY . .
RUN composer dump-autoload --optimize --no-dev

# Кэширование статики Filament и прав доступа
RUN php artisan filament:assets \
    && chown -R www-data:www-data /app/storage /app/bootstrap/cache

ENV OCTANE_SERVER=frankenphp
EXPOSE 8000

# На Railway для сервиса API используется эта команда старта;
# для сервиса queue-worker в настройках Railway укажи Start Command: php artisan queue:work redis --sleep=3 --tries=3
CMD ["sh", "-c", "php artisan migrate --force && php artisan config:cache && php artisan route:cache && php artisan octane:frankenphp --host=0.0.0.0 --port=${PORT:-8000} --workers=4 --max-requests=500"]
```
