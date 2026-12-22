# Profi TJ — маркетплейс мастеров в Таджикистане

> Рабочее название бренда: **Profi TJ** (утверждается отдельно). Аналог Profi.ru для Таджикистана:
> клиент публикует заказ, проверенные мастера («усто») откликаются, контакты открываются за плату из кошелька.
> Валюта — **сомони (TJS)**, города — Душанбе, Худжанд и др. Локализация **ru / tg** с первого дня.

Приватный монорепозиторий MVP: backend + web-лендинг + мобильное приложение (iOS & Android).
Полная продуктовая спека — [ROADMAP.md](ROADMAP.md), бизнес-план — [docs/business-roadmap.md](docs/business-roadmap.md),
API-контракт — [docs/api-contract.md](docs/api-contract.md).

---

## Состав монорепо

| Каталог | Стек | Назначение |
|---|---|---|
| `php_backend/` | Laravel 12, PHP 8.4, Pest, PostgreSQL + PostGIS, Redis, Filament | Модульный монолит: API `/api/v1`, админка, ledger кошелька, KYC, модерация |
| `web_landing/` | Next.js 15 (App Router), TypeScript, Tailwind v4, Vitest | SEO-лендинг и публичные страницы мастеров (`/specialists/[id]`, Schema.org), промо-регистрация усто |
| `admin-panel/` | Next.js 15, TypeScript, Tailwind v4, Vitest | Операторская панель на JSON API Laravel (`POST /api/desk/*`): вход по OTP существующего `admin`/`moderator`, токен Sanctum (`ability: panel`) только в httpOnly-cookie на сервере Next. Вторая поверхность модерации рядом с Filament; матрица паритета — в [docs/api-contract.md](docs/api-contract.md). Фото паспорта панель не показывает (только Filament, временная ссылка 5 минут) |
| `app_flutter/` | Flutter 3.50 / Dart, Clean Architecture + BLoC/Cubit, `go_router`, `dio`, `freezed` | Единое приложение Клиент ↔ Специалист, Material 3 (light/dark), ru/tg ARB |
| `docs/` | Markdown + PDF | Бизнес-роадмап, API-контракт, стартовый роадмап (PDF) |
| `ROADMAP.md` | Markdown | Продуктово-инженерная спека по спринтам, Dockerfile для Railway |
| `AGENTS.md` | Markdown | Правила для ИИ-агентов: ограничения, владение файлами, бренд, форматы |

Модули backend: `Auth`, `Billing`, `Catalog`, `Chat`, `Orders`, `Reviews`, `Specialist`, `Verification`.
Кросс-модульные обращения — только через `Contracts/`-интерфейсы, DTO (`spatie/laravel-data`) и события.

---

## Ключевые продуктовые правила

- **Guest Mode**: каталог, анкеты мастеров и черновик заказа доступны без входа. Телефон запрашивается
  только при публикации заказа или отклике. Обязательны `DELETE /api/v1/auth/account` и `POST /api/v1/reports`
  (требования ревью App Store / Google Play).
- **Роли**: один аккаунт, переключение Клиент ↔ Специалист. Первая активация специалиста создаёт анкету. Деньги при активации не начисляются.
- **Деньги**: TJS, `decimal(10,2)`, в API — строки (`"5.00"`). ID — UUID-строки (**UUID v7**), даты — ISO 8601.
- **Ledger неизменяем**: баланс меняется только строками `wallet_transactions` внутри
  `DB::transaction` + `lockForUpdate()`. Бонусный баланс списывается первым.
- **Отклики**: 3–10 TJS по категории. Открытие контакта (в том числе выбором мастера) оплачивается отдельно.
  Отклик без открытых контактов возвращается при отмене или завершении заказа; заказ без выбранного мастера
  отменяется сам через 7 дней.
- **KYC**: фото паспорта/селфи только в приватный диск `private_kyc` (S3/R2), доступ через
  `temporaryUrl(..., +5 min)`. Публичные фото — `public_media`. Бейдж «Паспорт проверен».
- **Вход**: телефон +992 → OTP из 4 цифр (Telegram или SMS). В demo-режиме код `1111`.

---

## Быстрый старт

### Требования

- PHP 8.4 CLI + Composer
- Node.js 24 + npm
- Flutter 3.50.x / Dart
- PostgreSQL 16 + PostGIS и Redis — только для полноценного backend-прогона (тесты обходятся без них)

### Backend (`php_backend/`)

```bash
cd php_backend
cp .env.example .env          # секреты только локально, .env не коммитится
composer install
php artisan key:generate
php artisan migrate --seed    # PostgreSQL + PostGIS
php artisan test              # тесты на SQLite :memory: (PostGIS guarded по драйверу)
```

Тесты не требуют PostgreSQL/Redis: `phpunit.xml` использует SQLite `:memory:`,
`ST_*`-запросы и PostGIS-колонки защищены проверкой драйвера (`pgsql` → PostGIS, иначе Haversine/PHP-fallback).

Прод-деплой: [docs/railway-backend.md](docs/railway-backend.md). Образ — `php_backend/Dockerfile`
(FrankenPHP + Octane). Очередь и планировщик — отдельные сервисы того же образа.
Фрагмент Dockerfile в [ROADMAP.md](ROADMAP.md) §6 устарел, по нему не собирать.

### Web (`web_landing/`)

```bash
cd web_landing
npm ci
npm run test      # vitest
npm run build     # next build (SSG/SSR, sitemap, Schema.org)
npm run dev       # локальная разработка
```

Деплой — Vercel. SEO-страницы мастеров генерируются статически из демо-данных и принимают реальные UUID
(`dynamicParams`), JSON-LD: `Person`, `AggregateRating`, `Review`, `BreadcrumbList`.

### Админка (`admin-panel/`)

```bash
cd admin-panel
npm ci
npm test
npm run build
```

Панель подключена к боевому API: вход — одноразовый код существующего пользователя с ролью `admin` или `moderator` (учётку панель не создаёт), токен Sanctum остаётся в httpOnly-cookie `profi_admin_token` на сервере Next и в JS не попадает. Модератор видит заказы и жалобы без телефонов и без кнопок записи; запись — только у `admin`. Нужен `API_URL` на уже поднятый Laravel (см. `admin-panel/.env.example`); без него панель честно показывает, что API не настроен. Рядом живёт Filament (`/admin` в `php_backend`) — единственная поверхность с фото паспорта и полным CRUD; операторские действия и права обеих панелей сверяются по матрице паритета в [docs/api-contract.md](docs/api-contract.md).

### Mobile (`app_flutter/`)

```bash
cd app_flutter
flutter pub get
flutter analyze
flutter test
flutter run                 # demo-режим, если API_URL не задан
```

- **Demo-режим**: без `API_URL` приложение работает на `DemoStore`/`DemoData` (каталог, заказы, отклики,
  кошелёк, чаты, верификация). OTP-код `1111`. Экраны помечены бейджем «Демо-режим».
- **Боевой режим**: `--dart-define=API_URL=https://…` → dio-интерцепторы токена, обработка 401 → logout.
- Дизайн: **Material 3** (`ColorScheme.fromSeed` + тональные поверхности) + **Liquid Glass** — стеклянный хром
  поверх контента (панели, диалоги, снекбары, FAB, пикеры, expanding label в нижней навигации), Cupertino-переходы
  на iOS, хаптик, светлая и тёмная темы. На слабых Android blur снижается автоматически. Лендинг и админка — без стекла.
- Фото заказов сжимаются `flutter_image_compress` до ≤300 КБ перед загрузкой.

---

## Тесты и текущее состояние

| Часть | Команда | Результат на 11.12.2026 |
|---|---|---|
| Backend | `php artisan test` (+ Pint в CI) | 685 passed (3224 assertions); Pint чист |
| Web | `npx vitest run && npm run build` | 178 passed, 203 статические страницы |
| Admin | `npx vitest run && npm run build` | 27 passed |
| Flutter | `flutter analyze && flutter test` | 62 info (депрекация material.dart), 0 errors/warnings, 255 passed |

Линт (`npx next lint --max-warnings=0`) у обоих Next-приложений чистый и проверяется в CI.

Покрыто: OTP-флоу и сессии, переключение роли, ledger и возвраты откликов,
open-contact/choose и раскрытие телефона, черновик заказа и лимит фото, KYC-статусы, кошелёк и пополнение,
guest-навигация, локализация ru→tg, модалка отклика, SEO-метаданные и JSON-LD.

Остаток до сторов (см. ROADMAP, Спринт 5.4): релизные билды `flutter build ipa` / `appbundle` →
TestFlight / Google Play, push-уведомления (FCM/APNs) с боевым конфигом Firebase. Что ещё открыто по аудиту 11.12.2026 — [docs/audit-report.md](docs/audit-report.md).

---

## Дизайн и бренд

- Палитра: primary deep-blue `#2563EB`, navy-текст `#0F172A`, тёплый акцент amber `#F59E0B`, success `#16A34A`.
- Web: шрифт Inter, светлая тема. Mobile: Material 3 + Liquid Glass, светлая + тёмная.
- Тон: «усто» (мастер), сомони (TJS), бейдж «Паспорт проверен». Без неона и кислотных градиентов; glassmorphism запрещён на лендинге и в админке, в мобильном приложении — Liquid Glass (см. выше).

---

## Документация

- [ROADMAP.md](ROADMAP.md) — спека по спринтам (backend, web, Flutter), чек-листы сторов, Dockerfile.
- [docs/business-roadmap.md](docs/business-roadmap.md) — бизнес-план, юнит-экономика, этапы запуска.
- [docs/api-contract.md](docs/api-contract.md) — контракт `/api/v1`: формы ответов, коды ошибок, деньги/UUID/даты.
- [docs/Profi_TJ_Startup_Roadmap.pdf](docs/Profi_TJ_Startup_Roadmap.pdf) — стартовый роадмап (PDF).
- [AGENTS.md](AGENTS.md) — правила для ИИ-агентов и параллельной разработки (владение файлами, ограничения).

---

## Безопасность и приватность

- Секреты (APP_KEY, токены Telegram/SMS-шлюзов, платёжные HMAC, R2-ключи) — только в `.env`,
  в репозитории лишь пустые `.env.example`.
- KYC-фото недоступны публично: приватный диск + временные ссылки на 5 минут.
- UGC-модерация: `POST /reports` (spam / fraud / abuse / other), удаление аккаунта по запросу пользователя.
- Платёжные вебхуки проверяют криптографическую подпись (HMAC) и идемпотентны.

---

## Статус

Приватный репозиторий. MVP функционально завершён (backend + web + Flutter), ведётся подготовка
к публикации в сторах. Все права защищены.