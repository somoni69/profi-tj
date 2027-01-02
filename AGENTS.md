# AGENTS.md — правила для ИИ-агентов монорепо Profi TJ

Маркетплейс мастеров в Таджикистане (аналог Profi.ru). Полная спека: [ROADMAP.md](ROADMAP.md). Бизнес-план: [docs/business-roadmap.md](docs/business-roadmap.md). API-контракт: [docs/api-contract.md](docs/api-contract.md). Что ещё открыто после аудита: [docs/audit-report.md](docs/audit-report.md). Старые отчёты `audit-report-2026-11-27` и `audit-report-2026-12-04` удалены, закрытые находки заново не чинить.

## Жёсткие ограничения (нарушать нельзя)

1. **Никаких серверов на этой машине.** Не запускать `php artisan serve`, `octane:start`, `queue:work`, PostgreSQL, Redis, `npm run dev`/`next dev` (оставлять висеть), эмуляторы. Только код и тесты. Бэкенд поднимут на другом устройстве.
2. **Тесты Laravel — на SQLite `:memory:`** (phpunit.xml). PostGIS-колонки и `ST_*`-запросы guarded по драйверу (`pgsql` → PostGIS, иначе Haversine/PHP-fallback). Тесты должны проходить без PostgreSQL и Redis.
3. **Не копировать код из других проектов пользователя** (CRM и т.п.) — всё пишется с нуля по ROADMAP.md.
4. **UUID v7** (`HasVersion7Uuids`) во всех публичных таблицах. Никаких autoincrement id.
5. **Счётчик откликов неизменяем**: остаток меняется только через `ResponseLedger` — строка `response_entries` внутри `DB::transaction` + `lockForUpdate()` (временно не списывается в бесплатном режиме). Приветственных бонусов нет: не начислять ни деньги, ни отклики при регистрации и активации.
6. **Модульный монолит**: кросс-модульные обращения только через `Contracts/` интерфейсы, DTO (`spatie/laravel-data`) и события. Прямые запросы в чужие таблицы запрещены (свой модуль — свои модели). Разрешённые исключения (ревизия 10.12.2026, рефакторинг не делается): модель `Auth\Models\User` как общая identity во всех модулях; Eloquent-связи по FK (`User→City/Order/OrderBid/SpecialistProfile`, `Chat→Order`, `Review→Order`, `SpecialistService→Category`); exists/uuid-валидации чужих справочников в FormRequest (`Orders` → `Catalog`). Всё остальное между модулями — только контракты/DTO/события; новые прямые импорты чужих сервисных моделей не добавлять.
7. **Локализация ru/tg** с первого дня: `name_ru`/`name_tg`, ARB `ru`/`tg` во Flutter.
8. **Guest Mode**: каталог, анкеты, черновик заказа — без авторизации. Телефон только при публикации/отклике. Обязательны `DELETE /api/v1/auth/account` и `POST /api/v1/reports`.
9. **KYC-фото** только в диск `private_kyc` (S3), доступ через `temporaryUrl(..., +5 min)`. Публичные фото — `public_media`.
10. **Не делать git-коммиты** без явной просьбы пользователя. Не трогать `.env` чужих проектов.

## Инструменты (Windows, Git Bash)

- PHP 8.4 CLI + Composer: **в каждом Bash-вызове** `export PATH="/c/Users/Farzod/tools/php:$PATH"`; composer = `php /c/Users/Farzod/tools/composer.phar`.
- Flutter 3.50.1 / Dart: `flutter` на PATH. Node 24 + npm на PATH.
- Laravel-тесты: `php artisan test` (или `php vendor/bin/pest`). Сборка web: `npm run build`.

## Владение файлами (строгое, параллельные агенты)

| Агент | Владеет | Не трогает |
|---|---|---|
| A (core) | `php_backend/` корень, composer.json/lock, bootstrap/, config/, database/, app/Enums/, app/Support/, app/Modules/*/Contracts, Models, ServiceProvider-скелеты, routes-загрузчик, tests/Pest.php, TestCase, phpunit.xml, Dockerfile, docker/, .env.example, factories | — |
| B (Auth) | `app/Modules/Auth/**` (кроме Models/Contracts от A; свои Services/Http/Events/Jobs/routes можно), `tests/{Unit,Feature}/Auth/` | чужие модули, config/, database/, composer |
| C (Billing) | `app/Modules/Billing/**` (аналогично), `tests/{Unit,Feature}/Billing/` | то же |
| D (Orders/Catalog/Specialist) | `app/Modules/{Orders,Catalog,Specialist}/**`, `tests/{Unit,Feature}/{Orders,Catalog,Specialist}/` | то же |
| E (Filament) | `app/Filament/**`, `app/Providers/Filament/**`, `tests/Feature/Admin/`, `admin-panel/**` | модули, database |
| H (Chat/Reviews/Verification) | `app/Modules/{Chat,Reviews,Verification}/**`, `tests/{Unit,Feature}/{Chat,Reviews,Verification}/` | то же |
| F (web) | `web_landing/**` | всё остальное |
| G (flutter) | `app_flutter/**` | всё остальное |

- `config/profi.php` и миграции владеет A. Нужны изменения — писать в отчёт, не править самому.
- Модуль-провайдер: A создаёт скелет, владелец модуля добавляет биндинги своих контрактов и маршруты.
- Чужие тесты не «зеленить» — если чужой тест сломан, сообщить в отчёте.

## Бренд и дизайн (рабочее название «Profi TJ», бренд утверждается отдельно)

- Доверие и чистота. Web (редизайн 23.12.2026): primary — красный из логотипа `#C8161D`, графит `#17191D`, серый фон `#F3F4F5`, amber только для звёзд и предупреждений. Flutter — те же цвета (`AppColors`). Success `#16A34A`. Светлая тема по умолчанию, во Flutter + тёмная.
- Лендинг и админка: без неона, glassmorphism, градиентных кислот. Шрифт web: Onest. Мобайл: Material 3 + **Liquid Glass** (стеклянный хром: панели, диалоги, снекбары, FAB, пикеры, expanding label) — только в `app_flutter/`, на web не переносить.
- Тон: «усто» (мастер), сомони (TJS), города Душанбе/Худжанде. Бейдж «Проверено» (tg «Санҷида шуд»).

## Деньги и форматы

- TJS, decimal(10,2), в API — строки `"5.00"`. ID — UUID-строки. Даты — ISO 8601.
- **Временный бесплатный режим (с 02.01.2027):** все сервисы бесплатные для клиентов и мастеров, все способы оплаты и маршруты оплаты (`/plans`, `/purchases`, `/admin/purchases*`) отключены (404). Таблицы БД, модели Billing и исторические записи журнала сохранены для возможного возврата оплаты. Прежняя схема (не действует): пакеты мастера (10 откликов за 100, 15 за 150, 30 за 250 сомони), чат клиента с мастером из анкеты (5 сомони разово), договорной тариф компании, оплата переводом с подтверждением админа.
- Мастера видят клиенты только после одобрения админом или модератором. Заказ завершается только с оценкой мастера.

## Отчёт агента (обязательно в конце)

Созданные файлы (ключевые), число тестов и результат прогонов, отклонения от ROADMAP/контракта, что нужно другим агентам/интегратору. Коротко, по делу.