# Аудит проекта Profi TJ — отчёт о слабых местах

**Дата:** 27.11.2026 · **Охват:** `php_backend/` (Laravel 12), `web_landing/` (Next.js 15.5.29), `app_flutter/` (Flutter 3.47)
**Режим:** read-only. Файлы проекта не изменялись, git-коммитов не делалось. Эмпирические проверки выполнялись в изолированных harness'ах в системной temp-папке.

---

## 0. Резюме

Проект функционально собран: бэкенд, лендинг и мобильное приложение работают, тесты зелёные, документация ведётся. Но **монтажные работы не доведены до конца** — стыки между тремя частями (каталог, контракт API, деплой) разъехались, а три финансовых/правовых механизма работают не так, как задумано.

| Часть | Тесты | Сборка | Вердикт |
|---|---|---|---|
| `php_backend` | 427 passed (2060 assertions) | — | ❌ 6 Critical + 10 High |
| `web_landing` | 78 passed (7 файлов) | ✅ 171 страница, First Load JS 129–132 kB | ❌ 1 Critical + 4 High |
| `app_flutter` | 93 passed | ⚠️ analyze: 43 `info` (депрекация `material.dart`), 0 errors/warnings | ❌ 2 Critical + 2 High — релизная сборка нерабочая |
| **Итого** | **598 тестов зелёные** | | **9 Critical · 16 High · 33 Medium · 32 Low** |

### Топ-12: что чинить первым

1. **Welcome-бонус 100 TJS фармится бесконечно** — удалить аккаунт → зарегистрироваться на тот же номер → новый бонус. Деньги.
2. **Нет `.dockerignore`** — дев-`.env` (`APP_ENV=local`, `OTP_FIXED_CODE=1111`, `APP_DEBUG=true`) попадает в прод-образ. Если на платформе не выставлен `APP_ENV=production`, **код подтверждения входа — константа 1111**, то есть вход под любым номером, включая админский.
3. **Каталог веба и каталог БД разошлись**: 7 из 25 веб-слагов не существуют в БД. 4 из 20 опций формы мастера гарантированно отбрасываются с 422 → заявка теряется. 42 из 150 SEO-страниц гарантированно пустые.
4. **Крон возвратов рефандит живые заказы.** Через 48 часов опубликованный заказ становится неработоспособным: клиент не может выбрать мастера, мастер не может переоткликнуться.
5. **Кнопка «отменить заказ» в админке** меняет только статус, минуя сервис → деньги мастеров сгорают навсегда (отклики в статусе `rejected` не возвращаются никогда).
6. **Заблокированный в админке пользователь продолжает работать через API** — Sanctum-токены бессрочные, статус нигде не проверяется.
7. **`POST /api/v1/reports` требует авторизации** — прямое нарушение жёсткого требования AGENTS.md (п. 8) и блокер ревью App Store / Google Play.
8. **Удаление аккаунта не обезличивает UGC** — заказы, отзывы, чаты и кошелёк остаются у «Удалённого аккаунта», вопреки `api-contract.md:16`.
9. **SSG запекает фейковых мастеров** в статический HTML, JSON-LD и sitemap — поисковику предлагается индексировать выдуманных людей с выдуманными рейтингами.
10. **Android release-сборка без разрешения INTERNET** — релизный APK/AAB не может ходить в API вообще: каталог, лента, OTP, кошелёк показывают «Нет сети».
11. **iOS без `NSCameraUsageDescription`** — система убивает приложение при съёмке паспорта; KYC на iOS нерабочий, плюс гарантированный реджект App Store Review.
12. **Нет пагинации ни на вебе, ни в приложении** — бэкенд отдаёт 20 записей, клиенты берут только первую страницу и никогда её не показывают.

---

## 1. Как проверялось

**Базовая линия (прогонано мной):**

| Команда | Результат |
|---|---|
| `php artisan test` | 427 passed (2060 assertions), 67.5 с, SQLite `:memory:` |
| `flutter analyze` | 43 issues — все `info` (`deprecated_member_use`, `package:flutter/material.dart` deprecated после Flutter 3.47); 0 errors, 0 warnings |
| `flutter test` | 93 passed |
| `npx vitest run` | 78 passed (7 файлов) |
| `npm run build` | ✅ 171 статическая страница; `/[city]/[categorySlug]` — 151 путь (SSG), `/specialists/[id]` — 13 путей; `/api/leads` — dynamic |

**Метод:** 5 параллельных аудиторов по непересекающимся областям (Auth+Verification, Billing+ledger, Filament+инфра, Flutter, Web) + собственные сквозные проверки. Каждая находка подкреплена кодом; спорные — эмпирическими прогонами в изолированном harness'е вне репозитория.

**Покрытие по частям:**

| Область | Как проверена |
|---|---|
| Auth + Verification | отдельный аудитор (read-only пробы на SQLite in-memory) + собственная проверка OTP-цепочки и KYC-пути |
| Billing + ledger + вебхуки | отдельный аудитор (9 эмпирических прогонов, измерение балансов и ledger) |
| Filament + миграции + конфиг + Docker | отдельный аудитор (инвентаризация индексов, проверка целостности схемы, доверие прокси) |
| Web-лендинг + контракт | отдельный аудитор (харнесс на 13 контрактных сценариях, разбор артефактов сборки) + собственная сверка слагов |
| Flutter | отдельный аудитор (все ~110 файлов `lib/**` + 13 файлов `test/**`, платформенные конфиги) + собственная проверка AndroidManifest и Info.plist |
| **Orders + Catalog + Specialist + Chat + Reviews** | **проверено напрямую в основном сеансе** (полное чтение `OrderService`, `ChatService`, `ReviewService`, `GeoMatching`, `SpecialistProfileController`, `MatchSpecialistsJob`, всех Request-классов модуля) **+ пересечения, найденные аудитом Billing** (жизненный цикл откликов, возвраты, гонки ledger). Отдельный аудитор на эту область дважды не выдал результат и был остановлен — глубина покрытия здесь ниже, чем в остальных частях: не проверены N+1 в `SpecialistCardResource::attachServices`, поведение `RecalculateSpecialistRating` при `ReviewCreated` без `specialist_id`, кэш каталога под нагрузкой и полный перебор мариантов в `StoreOrderRequest`. |

**Секреты в репозитории не найдены.** `.env` и `.env.example` — только пустые значения, `.env` под `.gitignore`. Hardcoded-секретов в `config/**`, `app/**`, клиентах нет.

---

## 2. CRITICAL

### C1. Welcome-бонус 100 TJS фармится бесконечным циклом

**Файлы:** `php_backend/app/Modules/Auth/Services/AccountService.php:52-87`, `php_backend/app/Modules/Auth/Http/Controllers/AuthController.php:41-50`, `php_backend/database/migrations/2026_11_18_000003_make_phone_nullable_on_users_table.php`, `php_backend/app/Modules/Billing/Services/WalletService.php:204-214`

**Цепочка (проверена по коду, все четыре звена подтверждены):**
1. `users.phone` — nullable (миграция `2026_11_18_000003`).
2. `AccountService::deleteAccount()` → `anonymizedPhone()` видит nullable-колонку → возвращает `null` → **номер освобождается**.
3. `AuthController::verifyOtp()` → `User::firstOrCreate(['phone' => $phone], ...)` → создаётся **новый юзер с новым UUID**.
4. `switchRole(specialist)` → `creditWelcomeBonus($user)` → идемпотентность проверяется по `user_id` → у нового юзера строки нет → **ещё 100.00 TJS**.

**Триггер:** зарегистрироваться → `PATCH /api/v1/auth/role` (specialist, +100 TJS) → `DELETE /api/v1/auth/account` → снова `send-otp`/`verify-otp` с тем же номером → снова `PATCH /api/v1/auth/role`. Повторять бесконечно.

**Результат:** неограниченная добыча бонусных денег. Ограничение — только OTP rate-limit 5/сутки на номер. Старый кошелёк с 100 TJS при этом остаётся в ledger навсегда (не закрывается, не обнуляется), то есть сумма в обороте вдвое больше выданного.

**Исправление:** идемпотентность welcome-бонуса по **номеру** (не по `user_id`); при удалении аккаунта обнулять/закрывать кошелёк.

---

### C2. Нет `.dockerignore` — дев-`.env` попадает в прод-образ; OTP может стать константой `1111`

**Файлы:** `php_backend/Dockerfile:27` (`COPY . .`), `php_backend/.dockerignore` **отсутствует**, `php_backend/.env`

**Подтверждено:** `php_backend/.env` существует на диске и содержит `APP_ENV=local`, `APP_DEBUG=true`, `APP_URL=http://localhost`, `OTP_FIXED_CODE=1111`, заданный `APP_KEY`. Файл не отслеживается git (это правильно), **но `.gitignore` на docker-сборку не влияет** — в build-контекст попадает всё, и `COPY . .` копирует `.env` в финальный образ.

**Цепочка отказа:**
- `OtpService::generateCode()` (`app/Modules/Auth/Services/OtpService.php:99-108`): `if (app()->environment(['local','testing']) && filled($fixed)) return (string) $fixed;` → при `APP_ENV=local` код подтверждения — **константа `1111`**.
- `AuthServiceProvider::register()` в `local`/`testing` поднимает `LogOtpSender` вместо Telegram — то есть код вообще не отправляется, он известен заранее.
- `APP_DEBUG=true` → каждый HTTP-ответ содержит стектрейс и дамп окружения.
- `APP_URL=http://localhost` → битые абсолютные URL в вебхуках и signed-ссылках.
- локальный `vendor/` (с `pestphp/pest`, `mockery`, `faker`, `laravel/sail`) перезаписывает установленный `--no-dev` → dev-зависимости в финальном образе.

**Важная оговорка:** Laravel грузит `.env` иммутабельно — реальные переменные окружения, заданные на платформе, **перекрывают** файл. Поэтому катастрофа происходит не всегда, а именно тогда, когда оператор не выставил `APP_ENV=production`/`APP_DEBUG=false` в переменных Railway (Railway не задаёт `APP_ENV` сам). Итог: безопасность всей системы в проде зависит от того, помнит ли деплойер одну переменную. Плюс `APP_DEBUG=true` применяется, пока платформа не выставит `APP_DEBUG=false` явно, — даже при корректном `APP_ENV`.

**Исправление:** добавить `php_backend/.dockerignore` (`.env*`, `vendor/`, `node_modules/`, `storage/logs/*`, `bootstrap/cache/*.php`, `.git`) **до** `COPY . .`; в `docker/start-api.sh` — `export APP_ENV=production APP_DEBUG=false` перед `config:cache`.

---

### C3. Каталог веба разошёлся с сидером бэкенда — 7 из 25 слагов не существуют в БД

**Файлы:** `web_landing/src/lib/catalog.ts:99,135,163,207,226,242,255,264` vs `php_backend/database/seeders/TajikistanCatalogSeeder.php:68,76,80,87,88,100,110,112,116,121,122,125`

**Проверено мной независимо, полный дифф:**

| Есть в вебе, НЕТ в БД | Есть в БД, НЕТ в вебе |
|---|---|
| `santekhniki-i-elektriki`, `remont-tehniki`, `repetitory`, `tv-i-melkaya-tehnika`, `naveska-polok`, `angliyskiy`, `russkiy` | `santehnika-i-elektrika`, `remont-bytovoy-tehniki`, `repetitory-i-avtoinstruktory`, `televizory-i-melkaya-tehnika`, `naveshka-polok-i-karnizov`, `angliyskiy-yazyk`, `russkiy-yazyk`, `zamena-smesiteley-i-trub`, `mikrovolnovki-i-pylesosy`, `uborka-posle-remonta`, `remont-okon-i-balkonov`, `fizika` |

(в вебе `naveska-polok` — опечатка; в БД `naveshka-polok-i-karnizov`.)

**Триггер и последствия:**
- Форма мастера на `/master` шлёт `category_slug` из **вебового** каталога (`web_landing/src/lib/validation.ts:66`), бэкенд валидирует по **своему** (`StoreMasterLeadRequest.php:25`, `exists:categories,slug`) → **422**. Веб превращает его в **502 «Бэкенд ответил 422»** (`web_landing/src/app/api/leads/route.ts:39-44`) → заявка **не сохраняется и не видна никому**. Затронуто 4 из 20 опций формы: «ТВ и мелкая техника», «Навеска полок», «Английский язык», «Русский язык».
- `getSpecialists()` резолвит слаг через API → слага нет → `{data: []}` → **42 из 150 SEO-страниц (7 слагов × 6 городов) всегда пустые** («пока нет анкет в категории»).
- 3 из 5 карточек категорий на главной, все 6 ссылок «Города» и 3 из 5 ссылок футера ведут на пустые страницы.
- 12 категорий БД (30 % каталога) не имеют лендингов вообще.

**Исправление:** единственный источник правды — `GET /catalog/categories`; либо генерировать `lib/catalog.ts` из сидера, либо строить маршруты из ответа API. Добавить CI-тест «слаг веба ⊆ слаг БД».

---

### C4. Крон возвратов рефандит отклики по ЖИВЫМ заказам → заказ старше 48 ч неработоспособен

**Файлы:** `php_backend/app/Modules/Billing/Console/RefundExpiredBidsCommand.php:40-43`, `php_backend/app/Modules/Orders/Services/OrderService.php:164-166, 327-334`

```php
// RefundExpiredBidsCommand.php:40-43
->whereHas('order', fn ($query) => $query->whereIn('status', [
    OrderStatus::Published,   // ← живой заказ
    OrderStatus::Cancelled,
]))
```

**Цепочка отказа (проверена мной по коду):**
1. Крон (hourly) отбирает bids со статусом `sent`/`viewed_by_client` старше 48 ч по заказам в статусе `published` → ставит `status = refunded`, возвращает деньги мастеру.
2. `OrderService::choose()` (стр.164-166) разрешает только `Sent`/`ViewedByClient`/`ContactsExchanged` → **«Отклик уже обработан.»** → клиент не может выбрать ни одного мастера.
3. `OrderService::assertCanBid()` (стр.327-334) проверяет `exists()` по `(order_id, specialist_id)` без учёта статуса → **«Вы уже откликнулись на этот заказ.»** → мастер не может переоткликнуться (плюс `UNIQUE(order_id, specialist_id)`).

**Результат:** через 48 часов жизни опубликованного заказа он де-факто мёртв — все лиды откатились, клиент застревает. Затрагивает 100 % заказов старше двух суток, то есть основной поток.

**Расхождение со спецификацией:** ROADMAP.md:228 и `api-contract.md:51` требуют возврата **только при отмене заказа клиентом** («возврат сразу при cancel; крон добивает зависшие»). Текущий тест `tests/Feature/Billing/RefundExpiredBidsCommandTest.php:54` закрепляет противоположное поведение.

**Исправление:** убрать `OrderStatus::Published` из выборки крона (только `Cancelled`); статус `refunded` не должен закрывать bid для `choose()`/`openContact()`.

---

### C5. Отмена заказа в админке идёт в обход `OrderService::cancel()` — деньги мастеров сгорают навсегда

**Файлы:** `php_backend/app/Filament/Resources/OrderResource.php:199-216` vs `php_backend/app/Modules/Orders/Services/OrderService.php:290-305`

```php
// OrderResource.php:210 — админка меняет ТОЛЬКО статус
$record->update(['status' => OrderStatus::Cancelled]);
```

Сервисный путь дополнительно возвращает деньги и переводит bid в `refunded`. Крон отбирает только `sent`/`viewed_by_client` — статус `rejected` в фильтр **не входит**.

**Результат (измерено):** bid `rejected` (возникает после `choose()`, когда остальным мастерам отклоняют отклик) **никогда не возвращается: 3–10 TJS сгорают навсегда**, админка показывает «Отменён» без признака потери денег, а статус bid остаётся `rejected` вместо `refunded` → рассинхрон ledger и заказов. Bid `sent` возвращается, но не сразу, а через ≥48 ч (кроном) вместо мгновенного возврата при отмене.

**Исправление:** действие `cancel` в Filament должно вызывать сервисный контракт модуля Orders; минимально — расширить фильтр крона до `rejected`.

---

### C6. Блокировка пользователя в админке не отзывает доступ к API

**Файлы:** `php_backend/app/Filament/Resources/UserResource.php:186-193`, `php_backend/app/Modules/Auth/Http/Controllers/AuthController.php:52-54`, `php_backend/bootstrap/app.php:14-16`, `php_backend/config/sanctum.php:53`

**Триггер:** админ блокирует спамера/фродера. `blockAction` пишет только `status = blocked`; токены не отзываются. В API **ни один middleware не проверяет `UserStatus`** (`bootstrap/app.php` → `withMiddleware()` пуст), а `config/sanctum.php:53` → `'expiration' => null` — токены бессрочные.

**Результат (проверено пробой):** `GET /api/v1/auth/me` с токеном заблокированного пользователя → **HTTP 200 с данными**. Он продолжает публиковать заказы, откликаться (списывая баланс), создавать чаты, читать свой KYC-статус. Модалка админки при этом обещает «Пользователь потеряет доступ к приложению и админке» — срабатывает ровно половина.

**Исправление:** middleware на группе `auth:sanctum`, возвращающий 403 при `status !== Active`; либо отзыв всех `personal_access_tokens` в `blockAction`; задать конечный `SANCTUM_TOKEN_EXPIRATION`.

---

### C7. `POST /api/v1/reports` требует авторизации — блокер ревью сторов

**Файлы:** `php_backend/app/Modules/Reviews/routes/api.php:12-15`, `php_backend/app/Modules/Reviews/Http/Requests/StoreReportRequest.php:17-20`, `php_backend/database/migrations/2025_01_01_000018_create_reports_table.php:15`

```php
// Reviews/routes/api.php:12-15
Route::middleware('auth:sanctum')->group(function (): void {
    Route::post('/orders/{order}/reviews', [ReviewController::class, 'store']);
    Route::post('/reports', [ReportController::class, 'store']);   // ← внутри auth
});
```

`StoreReportRequest::authorize()` → `return $this->user() !== null;`. Миграция: `foreignUuid('reporter_id')->constrained('users')` → **NOT NULL**.

**Нарушение:** AGENTS.md п. 8 — «Обязательны `DELETE /api/v1/auth/account` и `POST /api/v1/reports`»; README — «(требования ревью App Store / Google Play)». `DELETE /auth/account` присутствует, а `POST /reports` — нет: гость не может пожаловаться. Снятие `auth:sanctum` само по себе не поможет — потребуется `reporter_id` nullable и nullable-тип в `ReviewService::createReport(User $reporter, ...)`.

**Исправление:** `reporter_id` → nullable; `authorize()` → `true`; `createReport(?User $reporter, ...)`; rate-limit по IP.

---

### C8. Android release-сборка без разрешения INTERNET — приложение не может ходить в API

**Файлы:** `app_flutter/android/app/src/main/AndroidManifest.xml` (блока `<uses-permission>` нет вообще), `app_flutter/android/app/src/debug/AndroidManifest.xml:6`, `app_flutter/android/app/src/profile/AndroidManifest.xml:6`

**Подтверждено мной:** `src/main/AndroidManifest.xml` не содержит **ни одного** `<uses-permission>`. Разрешение `android.permission.INTERNET` объявлено только в `src/debug` и `src/profile` — то есть в вариантах сборки, которые никогда не попадают в стор.

**Триггер:** `flutter build appbundle` / `flutter build apk --release` → merged manifest варианта `release` собирается из `src/main` (+ `src/release`, которого нет) → INTERNET в него не попадает.

**Результат:** в прод-сборке **все** dio-запросы падают с socket-ошибкой. Каталог, лента заказов, OTP, кошелёк, чат — всё показывает «Нет сети». Приложение внешне выглядит рабочим (пустые списки), но нефункционально. Локально и в debug-сборке это не воспроизводится — разрешение там есть.

**Исправление:** добавить `<uses-permission android:name="android.permission.INTERNET"/>` в `android/app/src/main/AndroidManifest.xml`.

---

### C9. iOS Info.plist без `NSCameraUsageDescription` — система убивает приложение при съёмке паспорта

**Файл:** `app_flutter/ios/Runner/Info.plist`

**Подтверждено мной:** в Info.plist (69 строк) нет ключей `NSCameraUsageDescription` и `NSPhotoLibraryUsageDescription`. Из ключей безопасности присутствуют только `LSRequiresIPhoneOS`, `UIApplicationSceneManifest` и ориентации.

**Триггер:** iOS → «Снять фото» (паспорт/селфи) в `app_flutter/lib/features/verification/presentation/pages/verification_page.dart:120,130` → UIKit бросает `NSInvalidArgumentException` («attempted to access privacy-sensitive data without a usage description») → **процесс завершается**.

**Результат:** KYC (чек-лист Спринта 5.4) на iOS нерабочий; гарантированный реджект App Store Review (usage descriptions обязательны). Затрагивает и галерею: `create_order_page.dart:88`, `profile_edit_page.dart:179`.

**Исправление:** добавить `NSCameraUsageDescription` и `NSPhotoLibraryUsageDescription` в `Info.plist`.

---

## 3. HIGH

### H1. TOCTOU в ledger: проверка идемпотентности идёт ДО блокировки кошелька, UNIQUE-констрейнта нет

**Файлы:** `php_backend/app/Modules/Billing/Services/WalletService.php:76-88, 175-186, 204-214`, `php_backend/database/migrations/2025_01_01_000010_create_wallet_transactions_table.php:26`

```php
$existing = WalletTransaction::query()->where('user_id', $user->id)
    ->where('type', WalletTransactionType::WelcomeBonus)->first();
if ($existing !== null) { return $existing; }   // ← проверка без блокировки
$wallet = $this->lockedWallet($user->id);        // ← lockForUpdate() уже поздно
```

Подтверждённый порядок SQL: `select wallet_transactions …` → `select wallets … for update` → `insert`. Вторая транзакция читает ledger **до** ожидания блокировки → двойное списание `contact_open_price_tjs` или двойной welcome-бонус (200 вместо 100). В БД ни одного составного UNIQUE — только `wallet_transactions_user_id_created_at_index` (не unique).

**Исправление:** `UNIQUE (user_id, type, reference_type, reference_id)`; для `welcome_bonus` — `UNIQUE(user_id, type)`; проверку выполнять после захвата `lockForUpdate()`.

### H2. `chargeForBid` — единственный метод ledger без идемпотентности

**Файл:** `php_backend/app/Modules/Billing/Services/WalletService.php:54-70`

Списание за отклик не имеет guard'а по `reference_type='order_bid'` + `reference_id`, в отличие от `creditTopup`/`creditWelcomeBonus`/`refundBid`/`chargeForContactOpen`. Обоснование в докблоке неверное: `UNIQUE(order_id, specialist_id)` гарантирует одну строку **отклика**, а не одно **списание**. Сегодня единственный вызывающий (`OrderService::placeBid`) лочит заказ и проверяет `assertCanBid()`, поэтому двойного списания нет — но эшелонированной защиты нет, и снятие блокировки заказа превращает дефект в реальное двойное списание.

### H3. Гонка в `choose()` — статус заказа не перепроверяется внутри транзакции

**Файл:** `php_backend/app/Modules/Orders/Services/OrderService.php:154-185`

`placeBid()` внутри транзакции повторно вызывает `assertCanBid()` на залоченной модели (стр.105). `choose()` — нет: проверка статуса заказа (стр.158) и статуса bid (стр.164) выполняются **до** `DB::transaction`, а внутри (стр.168-185) статус залокированного заказа не сверяется.

**Триггер:** два параллельных `choose()` с разными `bid_id` от одного клиента (двойной тап, ретрай, два устройства). Оба проходят внешние проверки → первый коммитит (заказ → `in_progress`, его bid → `accepted`, остальные → `rejected`) → второй, дождавшись блокировки, **не сверяет статус** и перезаписывает `chosen_specialist_id`; его `update()` (стр.180-184) переводит bid первого мастера в `rejected` **без возврата денег**, а первый мастер уже получил пуш «Вас выбрали!».

### H4. SSG запекает фейковых мастеров в HTML, JSON-LD и sitemap

**Файлы:** `web_landing/src/lib/api.ts:53-136` (catch → demo), `web_landing/src/app/[city]/[categorySlug]/page.tsx:25-32, 73-81`, `web_landing/src/app/specialists/[id]/page.tsx:48-50`, `web_landing/src/app/sitemap.ts:26-33`

`getSpecialists`/`getSpecialist` ловят **любую** ошибку и возвращают demo-данные. При `next build` с недоступным API (штатная ситуация — бэкенд поднимают на другой машине) в `.next/server/app/dushanbe/santekhniki.html` попадает вымышленный «Далер Рахимов», а в JSON-LD:

```json
{"@type":"Person","name":"Далер Рахимов",
 "aggregateRating":{"ratingValue":"4.90","reviewCount":87,"bestRating":"5","worstRating":"1"}}
```

Ни в JSON-LD, ни в `<title>`, ни в sitemap нет пометки «демо». `sitemap.xml` содержит **12 вымышленных анкет** — сайт прямо просит поисковик индексировать фейковых людей с фейковыми рейтингами (риск санкций Google за поддельные отзывы в разметке). Сборка **не падает**; фейк фиксируется навсегда: `initialRevalidateSeconds: false`, ISR нет.

**Смягчающее:** в видимой части пометка есть — `DemoNotice` на странице категории и на анкете, бейдж «Пример анкеты». Проблема именно в машиночитаемых слоях и в отсутствии fail-fast.

**Исправление:** при `source === "demo"` не отдавать fake-данные в JSON-LD и исключать demo-URL из sitemap; при сборке с недоступным API — падать, а не запекать фейк.

### H5. Фронт ждёт `city.slug` и `services[].category_slug`, которых бэкенд не отдаёт → 500 на странице анкеты

**Файлы:** `web_landing/src/lib/types.ts:37-50` vs `php_backend/app/Modules/Specialist/Http/Resources/SpecialistCardResource.php:37-47`, `SpecialistServiceResource.php:20-26`

Бэкенд отдаёт `city: {id, name_ru, name_tg}` (без `slug`) и `services[]: {id, category_id, price_from_tjs, price_unit, comment}` (без `category_slug`). Веб на них опирается:
- `profile.city.slug` → `undefined` → `<title>` анкеты «— Мастер в Душанбе» вместо «— Сантехники в Душанбе»;
- `services[].category_slug` → `undefined` → **все услуги подписаны «Услуга»** (на 150 карточках категорий + на анкете);
- `profile.city` у бэкенда может быть **`null`** (`SpecialistCardResource.php:37-41`) → `profile.city.name_ru` → **TypeError → 500 на всей странице анкеты**.

**Исправление:** резолвить слаги через `GET /catalog/*` по `category_id`/`city_id`; `city` — nullable-safe.

### H6. `/api/leads` подменяет коды бэкенда и теряет `Retry-After`

**Файлы:** `web_landing/src/app/api/leads/route.ts:39-45`, `web_landing/src/lib/api.ts:156-158`, `web_landing/src/lib/validation.ts:80-82`

- **Лимит комментария:** веб разрешает до **1000** символов (`validation.ts:80`), бэкенд — `max:500` (`StoreMasterLeadRequest.php:27`) → комментарий 501–1000 проходит клиентскую валидацию → 422 → веб отдаёт **502 «Бэкенд ответил 422»**.
- **429 → 502**, заголовок `Retry-After` отбрасывается → клиент не может отступить, а пользователю показывают «Не получилось отправить заявку» вместо «Слишком много заявок, попробуйте завтра».

### H7. `trustProxies` не настроен — rate-limit лидов общий на весь сайт (5 заявок/сут)

**Файлы:** `php_backend/bootstrap/app.php:14-16`, `php_backend/app/Modules/Specialist/Http/Controllers/MasterLeadController.php:21-29`

```php
$key = 'master-lead:'.$request->ip();
if (RateLimiter::tooManyAttempts($key, self::DAILY_LIMIT)) { /* 429 */ }
```

`TrustProxies` в проекте отсутствует → `X-Forwarded-For` игнорируется. Лендинг проксирует заявку **с сервера Next** → бэкенд видит IP веб-сервера, а не мастера. Итог: **5 заявок в сутки на весь сайт**, а не на мастера. Проверено пробой: 6-й лид получает 429 → веб отдаёт 502. Любой бот с 6 запросами выжигает квоту легитимным мастерам.

**Исправление:** `trustProxies` + проброс реального IP + собственный rate-limit на `/api/leads` по IP клиента.

### H8. Пагинации нет ни на вебе, ни в приложении

**Файлы:** `web_landing/src/lib/api.ts:45-46, 110-114`; `app_flutter/lib/core/network/api_client.dart:80-85`; `php_backend/app/Modules/Specialist/Http/Controllers/SpecialistController.php:91`, `OrderController.php:52,100`

Бэкенд отдаёт `paginate(20)`. Клиентский `request()`/`_unwrap()` возвращают только `body['data']`, теряя `meta`/`links`. В `ApiResult` их нет вообще. В приложении grep по `loadMore|hasMore|page|cursor` в `features/orders/**` — **пусто**.

**Результат:** мастер видит только 20 новых заказов — навсегда; в городе/категории видны только первые 20 мастеров. `ItemList` в JSON-LD при этом объявляет `numberOfItems: 20`.

**Масштаб (подтверждено в приложении):** grep по `app_flutter/lib/**` на `meta|hasMore|loadMore|nextPage|per_page|current_page|cursor` → **ноль функциональных совпадений**. Под ограничение попадают: лента заказов, «Мои заказы», «Мои отклики», каталог мастеров, история кошелька, отзывы мастера (15), история чата (30). Pull-to-refresh перезапрашивает ту же первую страницу. Контракт `docs/api-contract.md:76` описывает `{data, links, meta{current_page,last_page,per_page,total}}` — и клиентский слой это `meta` выбрасывает.

**Исправление:** прокинуть `meta` в клиентский слой и вывести пагинацию/«показать ещё».

### H9. `DELETE /auth/account` не обезличивает UGC и не закрывает кошелёк

**Файлы:** `php_backend/app/Modules/Auth/Services/AccountService.php:52-71`, `php_backend/app/Modules/Verification/VerificationServiceProvider.php:31-34`

Слушатель `AccountDeleted` в проекте **один** — от модуля Verification (удаление KYC-фото). Слушателей от Orders/Reviews/Chat/Billing, о которых говорит докблок (`AccountService.php:69`), **нет**. Удаление — soft-delete, поэтому FK `cascadeOnDelete` (`orders.client_id`, `order_bids.specialist_id`, `reviews.*`, `chats.*`, `chat_messages`, `wallets`, `wallet_transactions`) **не срабатывает** — все строки остаются привязанными к «Удалённому аккаунту».

**Результат (проверено пробой):** после `deleteAccount` — `wallets` = 1 строка (bonus = 100.00), `wallet_transactions` = 1 строка. UGC (тексты отзывов, сообщения чатов, где юзер писал свой номер) остаётся в базе. Это не «полное удаление» по Guideline 5.1.1 / Указу РТ №23310, и нарушает `api-contract.md:16`.

### H10. На PostgreSQL у большинства FK-колонок нет индексов

**Файлы:** `php_backend/database/migrations/2025_01_01_000006_create_passport_verifications_table.php:15`, `..._000013_create_order_attachments_table.php:15`, `..._000008_create_specialist_portfolio_table.php:15`, `..._000007_create_specialist_services_table.php:16`, `..._000017_create_reviews_table.php:16`, `..._000011_create_payment_invoices_table.php:15`, `..._000012_create_orders_table.php:19`

`foreignUuid()->constrained()` создаёт FK, но **не индекс**; на pgsql (в отличие от MySQL) индексы по FK не создаются автоматически. Миграция `2026_11_19_000001_add_hot_path_indexes.php` закрыла только 4 таблицы. Фактически: `passport_verifications` — **вообще ни одного индекса**, `order_attachments` — нет, `specialist_portfolio` — нет, `reviews` — нет индекса по `specialist_id`, `payment_invoices` — нет по `user_id`, `orders` — нет по `district_id`.

**Результат:** seq-scan на публичных и «горячих» запросах — `GET /verification/status`, публичный `GET /specialists/{id}/reviews`, `GET /orders/{id}` (вложения), `MatchSpecialistsJob` (`whereIn('category_id')`).

### H11. Удаление категории с заказами → 500 в админке

**Файлы:** `php_backend/app/Filament/Resources/CategoryResource.php:136-138`, `.../Pages/EditCategory.php:17-20`, `php_backend/database/migrations/2025_01_01_000012_create_orders_table.php:17`

Guard в Filament проверяет только наличие подкатегорий, а `orders.category_id` объявлен `constrained()` без `onDelete` → RESTRICT. Проверено: `DELETE FROM categories` → `SQLSTATE[23000]: Integrity constraint violation` → 500 со стектрейсом (и утечкой при `APP_DEBUG=true`, см. C2).

### H12. Гео-функциональность не работает: координаты обнуляются, приложение их не умеет задавать

**Файлы:** `php_backend/app/Modules/Specialist/Http/Controllers/SpecialistProfileController.php:51-52, 62-67`, `app_flutter/lib/features/specialist/data/repositories/remote_specialist_repository.dart:56-62`

```php
// SpecialistProfileController.php:51-52 — единственные поля без сохранения прежнего значения
'base_latitude' => $data['base_latitude'] ?? null,
'base_longitude' => $data['base_longitude'] ?? null,
```

Остальные поля сохраняются как `?? $profile->поле`; координаты — как `?? null`. **Частичный PUT анкеты обнуляет координаты**, а `syncGeographyPoint()` обнуляет и PostGIS-колонку `base_location`.

**Со стороны клиента:** grep по `base_latitude|base_longitude|latitude|longitude` во всём `app_flutter/lib/**` — **ноль совпадений**. Приложение не умеет ни задать, ни отправить координаты. Проверено пробой: `GET /api/v1/auth/me` → 200; `PUT /api/v1/specialist/profile` с `{"bio":"..."}` → 200; `GET /api/v1/specialist/profile` → `base_latitude` = **null**.

**Результат:** geo-поиск «мастера рядом» в проде возвращает пустоту (обе ветки — pgsql и Haversine — требуют `whereNotNull` координат), а `MatchSpecialistsJob` из-за этого матчит всех на уровне города.

**Исправление:** `?? $profile->base_latitude`; добавить ввод координат в приложение (или брать гео из `city/district` при активации).

### H13. Локализация ru/tg на веб-лендинге отсутствует полностью

**Файлы:** `web_landing/src/lib/catalog.ts:11` (`type Locale = "ru"`), `web_landing/src/lib/i18n.ts:51` (`const dictionaries = { ru }`), `web_landing/src/lib/api.ts:37` (`"Accept-Language": "ru"`), `web_landing/src/lib/seo.ts:63` (`locale: "ru_RU"`)

Нарушен AGENTS.md п. 7 («Локализация ru/tg с первого дня») и ROADMAP §1.6. Нет `alternates.languages`/hreflang, нет `og:locale:tg`, нет таджикских URL. `name_tg`, который бэкенд **отдаёт** (`CityResource`, `CategoryResource`, `SpecialistCardResource`), в коде не используется — есть только объявления типов. Для двуязычного SEO это блокирует половину органики.

### H14. FCM-push не работает: приложение не отправляет токен устройства

**Файлы:** `php_backend/app/Modules/Orders/Services/Push/FcmPushNotifier.php:41-45`, `php_backend/app/Modules/Auth/routes/api.php:19`, `app_flutter/pubspec.yaml`

Бэкенд реализован качественно (JWT RS256 → oauth2 → FCM v1, кэш токена 55 мин, fallback в лог). Но: пакет `firebase_messaging` в `pubspec.yaml` **отсутствует**, а `PATCH /api/v1/auth/fcm-token` не вызывается из приложения — grep по `fcm-token|fcm_token|FcmToken` во всём `app_flutter/lib/**` не нашёл ни одного вызова. У каждого пользователя `fcm_token` пуст → `push.skipped: no fcm_token` для всех.

**Результат:** весь push-контур (`SendPushJob`, `MatchSpecialistsJob`, уведомления об отклике/контактах/выборе) в проде не доходит до устройства. README это перечисляет как остаток до сторов, но по факту это сквозной пробел: бэкенд-side кода готов, клиентской половины нет.

### H15. Рейтинг пересчитывается до коммита транзакции отзыва

**Файлы:** `php_backend/app/Modules/Reviews/Services/ReviewService.php:61`, `php_backend/app/Modules/Reviews/ReviewsServiceProvider.php:29`, `php_backend/config/queue.php:73`

`ReviewCreated::dispatch($review)` вызывается **внутри** `DB::transaction`, а `after_commit => false` для redis. Воркер может взять задачу до коммита → пересчёт видит состояние без нового отзыва → **рейтинг показывает неверное значение** (первый отзыв не влияет на средний балл). Пересчёт полный, поэтому следующий отзыв «починит» значение — но между ними пользователи видят неверный рейтинг, а при единственном отзыве — нулевой.

**Исправление:** `->afterCommit()` на dispatch либо `after_commit => true` в `config/queue.php`.

### H16. Порядок сообщений в чате перевёрнут в проде, а после отправки — ещё и ломается

**Файлы:** `app_flutter/lib/features/chat/presentation/cubit/chat_cubit.dart:46-56, 58-70`, `app_flutter/lib/features/chat/presentation/pages/chat_page.dart:100-105`; сервер: `php_backend/app/Modules/Chat/Services/ChatService.php:88-101`

**Триггер:** открыть любой чат в проде → сервер отдаёт `orderByDesc('created_at')` («свежие сверху» — это прямо в докблоке сервера) → `ChatCubit.load()` кладёт список как есть, без разворота → `ChatPage` рисует `state.messages[index]` сверху вниз → `_scrollToBottom()` уводит к `maxScrollExtent`, то есть к **самому старому** сообщению.

**Результат:** пользователь открывает чат и видит внизу **старейшее** сообщение, самое свежее — за пределами экрана вверху. Затем `ChatCubit.send()` **дописывает** новое сообщение в конец списка — оно оказывается ниже самого старого исторического. В проде чат фактически нечитаем.

**Демо-режим дефект маскирует:** `app_flutter/lib/core/demo/demo_data.dart:663-675` хранит сообщения от старых к новым (`msg-2` −1д2ч, `msg-3` −1д) — то есть демо-QA даёт ложный «зелёный» результат и этот баг в тестах не ловится.

**Исправление:** развернуть список при загрузке (`messages.reversed`) либо рендерить `ListView(reverse: true)`; отправку добавлять в том же порядке.

---

## 4. MEDIUM

| # | Находка | Файл:строка |
|---|---|---|
| M1 | Второй платёж по уже оплаченному инвойсу поглощается молча: HTTP 200, баланс не меняется, новый `provider_invoice_id` отбрасывается без следа — деньги забраны, не выданы, не учтены | `Billing/Services/PaymentService.php:110-113` |
| M2 | Вебхук: любое расхождение с форматом провайдера → 422/403 навсегда отбрасывает реальный платёж (провайдеры 4xx обычно не ретраят). Карантина/ручной сверки нет | `Billing/Http/Controllers/PaymentWebhookController.php:33-39`, `PaymentService.php:79-95` |
| M3 | `webhook_tolerance_seconds` — мёртвая конфигурация: replay-защиты нет, подпись считается только от raw body | `config/profi.php:40`, `Billing/Services/Payments/AbstractPaymentAdapter.php:45-54` |
| M4 | `TopupRequest` не ограничивает максимум → переполнение `decimal(10,2)` на PostgreSQL → 500 на зачислении, провайдер ретраит и снова получает 500 → платёж не зачисляется никогда | `Billing/Http/Requests/TopupRequest.php:22-27` |
| M5 | `chargeForContactOpen` без блокировки bid → инверсия порядка блокировок (bid→wallet в `refundBid`, wallet→bid в `openContact`) → взаимоблокировка; `DB::transaction` без `attempts` → нет авто-retry | `Billing/Services/WalletService.php:104,147`; `Orders/Services/OrderService.php:226-231` |
| M6 | `reference_id` в ledger означает разные сущности под одним `reference_type='order_bid'` (списание → ID заказа, возврат → ID отклика) — ledger не сходится при ручной сверке | `Billing/Services/WalletService.php:66-67, 157-158` |
| M7 | `createWallet` — неатомарный `firstOrCreate` на `GET /wallet` → при гонке 500; плюс read-эндпоинт создаёт строку | `Billing/Services/WalletService.php:46-52` |
| M8 | Крон не добивает `rejected`-отклики на отменённых заказах → деньги мастеру не возвращаются | `Billing/Console/RefundExpiredBidsCommand.php:38` |
| M9 | Счётчик попыток ввода OTP обнуляется при запросе нового кода → фактически 5 попыток **на каждый код**, а не на телефон | `Auth/Services/OtpService.php:47-51` |
| M10 | Rate-limit OTP привязан к IP: сейчас все клиенты за прокси делят один IP; при включении `trustProxies('*')` IP становится управляемым клиентом → неограниченные отправки OTP на любой номер | `Auth/Services/OtpService.php:34-43` |
| M11 | Ошибка записи в `private_kyc` не обрабатывается (`putFileAs` возвращает `false`) → в БД попадает ключ `'0'`, API отвечает «pending», второй файл — сирота в бакете | `Verification/Services/PassportVerificationService.php:48-49` |
| M12 | Fallback-SMS не ретраится: `$tries = 3`, но при `!success` только `Log::warning` — API уже отчитался «SMS отправлено», код не доставлен | `Auth/Jobs/SendOtpJob.php:26,33-40`; `OtpService.php:56-60` |
| M13 | KYC: старые фото удаляются **до** обновления записи, новые грузятся **до** транзакции → сбой БД = потеря истории модерации или «сироты» в бакете | `Verification/Services/PassportVerificationService.php:48-49, 59-61` |
| M14 | Listener `AccountDeleted` выполняется синхронно: сбой удаления из R2 → аккаунт уже soft-deleted, повторный вызов — no-op → **KYC-фото удалённого аккаунта остаются в бакете навсегда** | `Auth/Services/AccountService.php:52-71`; `Verification/Listeners/DeleteKycPhotosOnAccountDeleted.php` |
| M15 | В админке нет разделения прав: единственный флаг `is_admin` — любой админ блокирует пользователей, отменяет заказы (с потерей денег, C5) и правит каталог | `Filament/Resources/UserResource.php:41`; `Auth/Models/User.php:68-71` |
| M16 | Нет пути отзыва бейджа «Паспорт проверен»: `reject()` не сбрасывает `is_verified_passport`, повторная подача запрещена, в админке нет кнопки «отозвать» | `Filament/Resources/PassportVerificationResource.php:50-53`; `Filament/Support/PassportDecision.php:73-108` |
| M17 | `lead_price_tjs` не ограничен диапазоном 3–10 TJS ни в форме, ни в БД (default 0) → бесплатные отклики, платформа не зарабатывает | `Filament/Resources/CategoryResource.php:57-65`; `migrations/..._000003_create_categories_table.php:20-21` |
| M18 | Сессионная cookie админки без флага `Secure`; `SESSION_SECURE_COOKIE` и `OCTANE_HTTPS` в прод-шаблоне не заданы | `config/session.php:172`; `.env.example` |
| M19 | Dockerfile: контейнер работает от root, нет `HEALTHCHECK`, dev-зависимости в финальном образе; `migrate --force` на каждом старте реплики | `php_backend/Dockerfile:3-44`; `docker/start-api.sh:5` |
| M20 | Нет ISR: 150 страниц заморожены на момент сборки; появление мастера или смена цены видны только после редеплоя | `web_landing/src/app/[city]/[categorySlug]/page.tsx:25-32` |
| M21 | Падение API → реальные анкеты `/specialists/[id]` отдают **404** вместо 503 (soft-404) → поисковик может снять страницу из индекса | `web_landing/src/lib/api.ts:125-136`; `.../specialists/[id]/page.tsx:69-71` |
| M22 | `og:image` отсутствует на 165 страницах (Next shallow-merge заменяет `openGraph` целиком); `twitter:*` — общие для всего сайта | `web_landing/src/lib/seo.ts:58-66`; `.../app/layout.tsx:42-47` |
| M23 | JSON-LD не соответствует ожидаемым типам: на странице категории — `Service` + `ItemList` + `BreadcrumbList`, а нужен `ProfessionalService`/`LocalBusiness` (с `address`, `geo`, `areaServed`) → Google не покажет локальный блок | `web_landing/src/lib/seo.ts:82-90, 128-137` |
| M24 | `/master` включён в `sitemap.xml` (страница сбора лидов, а не SEO-посадочная); реальные анкеты в sitemap не попадают — только фейковые | `web_landing/src/app/sitemap.ts:13, 28-33` |
| M25 | Локаль пользователя задаётся один раз при регистрации по строгому сравнению `Accept-Language === 'tg'` (реальный `tg-TJ,ru;q=0.9` → `ru`); эндпоинта смены локали нет → пуши навсегда на русском | `Auth/Http/Controllers/AuthController.php:48` |
| M26 | Таймаут воркера (`--timeout=120`) **больше** `retry_after` (90) → риск двойного выполнения задач (дубль push, дубль OTP, дубль матчинга) | `docker/start-worker.sh`; `config/queue.php:71` |
| M27 | Форма мастера требует `experience_years`, хотя контракт делает поле опциональным → контракт-валидный payload без поля отвергается бэкендом | `web_landing/src/lib/validation.ts:70-78, 102-121`; `StoreMasterLeadRequest.php:26` |
| M28 | Demo-режим — дефолт для любой сборки без `API_URL`, и **два экрана с демо-данными вообще без бейджа «Демо-режим»**: анкета мастера и детали заказа → фейковые мастера с отзывами и рейтингом выглядят как настоящие. Защиты `kReleaseMode` в проекте нет | `app_flutter/lib/core/di/injection.dart:40-43, 62-93`; `features/orders/presentation/pages/order_details_page.dart`; `features/specialist/presentation/pages/specialist_page.dart` |
| M29 | Офлайн-кэш: нет TTL → протухшая лента отдаётся как свежая; кэш не чистится при logout/удалении аккаунта → ПДн удалённого пользователя остаются на устройстве; ключ не содержит user id → пользователь B видит имена клиентов из ленты пользователя A; хранится в plaintext | `app_flutter/lib/core/network/offline_cache.dart:13-27`; `features/auth/presentation/cubit/auth_cubit.dart:142-151, 160-165` |
| M30 | Серверные тексты ошибок показываются пользователю как есть — они на английском (`APP_LOCALE` по умолчанию `en`), а разобранная карта `errors` выбрасывается и нигде не используется | `app_flutter/lib/core/errors/failures.dart:49-59`; `core/network/api_client.dart:104-110` |
| M31 | `emit` после `close()` → необработанный `StateError` в 8 кубитах (в 4 других guard есть) — «Получить код» + мгновенный «назад» | `app_flutter/lib/features/auth/presentation/cubit/otp_cubit.dart:105-153`; `features/wallet/.../wallet_cubit.dart:55-81`; `features/orders/.../{feed_cubit,my_orders_cubit,my_bids_cubit}.dart`; `features/catalog/.../catalog_cubit.dart:57-66`; `features/chat/.../chat_list_cubit.dart`; `core/settings/settings_cubit.dart` |
| M32 | iOS-сборка неконсистентна: нет `Podfile`, сгенерированный SPM-пакет с **пустым** списком зависимостей и требует iOS 15.0 при цели 13.0, а `flutter_secure_storage` 9.2.4 не имеет SPM-поддержки | `app_flutter/ios/` (каталог `Podfile` отсутствует); `ios/Runner.xcodeproj/project.pbxproj` (`IPHONEOS_DEPLOYMENT_TARGET = 13.0`); `ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Package.swift:12` |
| M33 | `request()` в вебе жёстко шлёт `Accept-Language: "ru"` → серверные ответы всегда ru, даже когда бэкенд умеет отдавать `name_tg` | `web_landing/src/lib/api.ts:37` |

---

## 5. LOW

| # | Находка | Файл:строка |
|---|---|---|
| L1 | `Wallet` не защищён от прямой правки баланса, балансовые колонки в `$fillable` (в `WalletTransaction` — есть guard) | `Billing/Models/Wallet.php:31-35` |
| L2 | `Money::toCents` считает через `float` → непоследовательное округление половины (`"1.005"`→1.00, `"1.015"`→1.01) | `Billing/Support/Money.php:16-19` |
| L3 | `PaymentProviderRegistry` зашит в коде и может разойтись с `config('profi.payments.providers')` → 500 вместо 422; пустой секрет не проверяется на старте | `Billing/Services/Payments/PaymentProviderRegistry.php:16-21` |
| L4 | Каталог кэшируется на 5 минут и не инвалидируется при правке категории в админке | `Catalog/Http/Controllers/CatalogController.php:20,28` |
| L5 | `config/app.php:81-83`: `locale`/`fallback_locale` по умолчанию `'en'`, а не `'ru'` | `config/app.php:81-83` |
| L6 | Нет `config/cors.php` → `Access-Control-Allow-Origin: *` для любого origin, `Max-Age: 0` | `php_backend/config/` |
| L7 | Кросс-модульная запись из Filament в чужую модель (`SpecialistProfile` из Verification) — формальное нарушение правила модульного монолита | `Filament/Support/PassportDecision.php:48-51` |
| L8 | Устаревший докблок: утверждает, что `passport_*_s3_key` NOT NULL, хотя миграция `2026_11_18_000004` уже сделала их nullable | `Verification/Services/PassportVerificationService.php:111-113` |
| L9 | Нет ни команды, ни сидера для выдачи `is_admin` — первый вход в админку требует ручной правки БД | `database/seeders/DatabaseSeeder.php:13-15` |
| L10 | OTP-код и логин SMS-провайдера уходят в query-строку GET → попадают в access-логи шлюза | `Auth/Services/OsonSmsSender.php:36-43` |
| L11 | `is_admin` в `$fillable` модели `User` → любой будущий `User::create($request->all())` даст эскалацию до админа | `Auth/Models/User.php:41-52` |
| L12 | `GET /api/v1/user` отдаёт сырую модель вместо `UserResource` — в ответе `is_admin` | `php_backend/routes/api.php:6-8` |
| L13 | Sanctum-токены бессрочные (`expiration => null`) → украденный токен не истекает | `config/sanctum.php:53` |
| L14 | Проверка статуса при логине не покрывает `status=deleted` (сейчас недостижимо, но проверка `!== Active` устойчивее) | `Auth/Http/Controllers/AuthController.php:52` |
| L15 | Срок жизни OTP держится только на TTL кэша, `expires_at` при `verify` не сверяется | `Auth/Services/OtpService.php:47-51, 77-81` |
| L16 | Слишком старые/ложные комментарии в вебе: «эндпоинт `/leads` пока НЕ описан в api-contract.md» (описан, `api-contract.md:27`), «каталог идентичен сидеру» (18 из 25), «demo-id не индексировать» (индексируются) | `web_landing/src/lib/api.ts:138-143`; `catalog.ts:2-4`; `app/sitemap.ts:26-27` |
| L17 | Палитра «разъезжается»: `text-green-700` (#15803d) вместо токена `success` (#16a34a), `text-amber-700/800` вместо `accent` (#f59e0b) | `web_landing/src/components/ui/Badge.tsx:13,33` |
| L18 | Неиспользуемые ассеты бренда `profi_tj_icon_red.svg` / `profi_tj_icon_white.svg` (красный не входит в палитру) | `web_landing/public/brand/` |
| L19 | `web_landing/README.md` — дефолтный шаблон `create-next-app`, не описывает env/demo-режим/контракт | `web_landing/README.md` |
| L20 | Нет `error.tsx` / `loading.tsx` / `global-error.tsx` → дефолтная страница ошибки Next | `web_landing/src/app/` |
| L21 | Аватары/портфолио на сыром `<img>` с `eslint-disable`; `next/image` — только для логотипа | `web_landing/src/app/specialists/[id]/page.tsx:133-139` |
| L22 | `vitest.config.ts` — ESM-синтаксис в `.ts`, загружаемом как CJS (предупреждение Vite на каждом прогоне); плагин `vite-tsconfig-paths` уже поддерживается нативно | `web_landing/vitest.config.ts` |
| L23 | 40 пакетов Flutter имеют более новые версии, несовместимые с текущими constraint'ами (`flutter_secure_storage` 9.2.4 → 11.2.0, `go_router` 16.3.0 → 18.1.4) | `app_flutter/pubspec.yaml` |
| L24 | `new Date().getFullYear()` в футере запекается в статику на момент сборки | `web_landing/src/components/Footer.tsx:8` |
| L25 | Android release-сборка подписывается debug-ключом; `proguard-rules.pro` отсутствует → Play Console отклонит загрузку, а ключ публичный (отладочный keystore в `~/.android`) | `app_flutter/android/app/build.gradle.kts:32-38` |
| L26 | Имя приложения в лаунчере — `profi_tj` на Android и `Profi Tj` на iOS вместо бренда «Profi TJ» | `app_flutter/android/app/src/main/AndroidManifest.xml:3`; `ios/Runner/Info.plist:12` |
| L27 | Сжатие фото нарушает контракт «≤300 КБ»: при исчерпании цикла качества возвращается несжатый оригинал; промежуточные `profi_*.jpg` не чистятся | `app_flutter/lib/core/utils/image_picker_service.dart:10-30` |
| L28 | Профиль с телефоном хранится в plaintext `SharedPreferences` рядом с `flutter_secure_storage`, где лежит токен (ПДн вынесены наружу из защищённого хранилища) | `app_flutter/lib/features/auth/presentation/cubit/auth_cubit.dart:167-180` |
| L29 | Нет `FLAG_SECURE` на чувствительных экранах (KYC-фото, чат) → паспорт и переписка попадают в обзор недавних приложений и в скриншоты | `app_flutter/lib/features/verification/presentation/pages/verification_page.dart`; `features/chat/presentation/pages/chat_page.dart` |
| L30 | Установленный Flutter SDK — 3.50.1, а не 3.47.9 (расхождение с AGENTS.md); все 43 `deprecated_member_use` — следствие версии SDK, а не кода | `C:\flutter\bin\flutter.bat`; `AGENTS.md` |
| L31 | `jsonList` использует ленивый `.cast` → неверный payload роняет экран необработанным `TypeError` вместо `ErrorView` | `app_flutter/lib/core/utils/json_helpers.dart:2-8` |
| L32 | `OrderModel.category` помечен `required`, хотя бэкенд допускает `category: null` → `TypeError` вне иерархии `Failure` (практически недостижимо: FK NOT NULL) | `app_flutter/lib/features/orders/data/models/order_models.g.dart:14`; `php_backend/.../OrderCardResource.php:26-30` |

---

## 6. Пробелы процесса

1. **CI/CD отсутствует полностью.** Нет `.github/workflows/`, нет `docker-compose.yml`, нет `vercel.json`. Есть только `Dockerfile` + 3 скрипта под Railway. Никакого автоматического гейта на тесты/линт/сборку — все 427 тестов зелёные, но это ручной прогон.
2. **Нет `.dockerignore`** (см. C2) и нет `.dockerignore` для веба.
3. **Каталог продублирован в трёх местах** — сидер БД, `web_landing/src/lib/catalog.ts`, `app_flutter/lib/core/demo/demo_data.ts` — без единого источника правды. Отсюда C3.
4. **Неотслеживаемые исходники в рабочем дереве:** `app_flutter/lib/core/network/offline_cache.dart`, `app_flutter/test/core/{chat_model,demo_wallet,offline_cache}_test.dart`, `web_landing/src/components/Reveal.tsx` — все импортируются изменённым кодом. Коммит через `git commit -a` / `git add -u` **сломает сборку**.
5. **Соглашение об API живёт только в `docs/api-contract.md`** — нет машинной схемы (OpenAPI) и нет контрактных тестов, которые сравнивали бы реальные ресурсы Laravel с фронтовыми TS-типами. Расхождения (H5, C3, M27) существовали бы при любом CI.
6. **Ни одного e2e-теста через реальный стек.** 427 PHP-тестов мокают всё; 78 vitest — мокают ответы; 93 Flutter-теста — против demo-репозиториев. Стыки между слоями не проверяются ничем.
7. **README разошёлся с фактами:** «426 passed (2052 assertions)» → фактически 427/2060; «172 страницы (12 SSG-анкет)» → 171/13; «Flutter: 0 issues, 83 passed» → 43 info / 93 passed.
8. **Пустая директория `admin-panel/`** в корне репозитория — мёртвый артефакт (владелец по AGENTS.md — E, Filament живёт в `php_backend/app/Filament/`).

---

## 7. Рекомендуемый порядок работ

**Блокер релиза (до деплоя в прод и подачи в сторы):**
1. C8 + C9 — `INTERNET` в `src/main/AndroidManifest.xml` и `NSCameraUsageDescription`/`NSPhotoLibraryUsageDescription` в `Info.plist`. (Две правки — без них релизная сборка не ходит в сеть и падает на камере.)
2. C2 — `.dockerignore` + явные `APP_ENV`/`APP_DEBUG` в `start-api.sh`. (5 минут работы, снимает риск полного обхода аутентификации.)
3. C7 + H9 — гостевая жалоба и обезличивание при удалении аккаунта (требование сторов).
4. C3 + H5 — единый источник каталога и контракт полей `city`/`category_slug`.
5. C1 — идемпотентность welcome-бонуса по номеру.
6. L25 — release-подпись Android и ProGuard/R8-правила (иначе Play Console отклонит AAB).

**Блокер корректности бизнес-логики:**
7. C4 + C5 — жизненный цикл откликов и возврат денег (крон + Filament).
8. H1 + H2 + H3 — идемпотентность ledger и гонка `choose()` (UNIQUE-констрейнты + повторные проверки внутри транзакций).
9. H7 + H6 — rate-limit лидов и пробрасывание кодов бэкенда.
10. C6 — проверка статуса пользователя в `auth:sanctum`.
11. H16 — порядок сообщений в чате.
12. M31 — `emit` после `close()` в 8 кубитах.

**SEO и качество:**
13. H4 — fail-fast на сборке + исключить demo из JSON-LD/sitemap.
14. H8 — пагинация в вебе и приложении.
15. H13 + M33 — локализация tg на лендинге.
16. H12 + H14 — гео-координаты и FCM-токен (до релиза в сторах).
17. H10 — индексы по FK.

**Гигиена:**
18. CI/CD, контрактные тесты, `.dockerignore` для веба, коммит неотслеживаемых исходников, актуализация README, фиксация версии Flutter SDK.

---

## 8. Что проверено и оказалось корректным

**Backend:**
- **Ledger неизменяем** — прямых записей в `wallets.balance_tjs` / `bonus_balance_tjs` вне `WalletService` **нет нигде** в `app/` (grep по всему `php_backend/app` + отдельно `app/Filament`). `WalletTransactionResource` и `PaymentInvoiceResource` в Filament — read-only, ресурса на `Wallet` (правка баланса) нет. `WalletTransaction` бросает `RuntimeException` на UPDATE/DELETE.
- **Бонус списывается первым** — `debit()` корректен; при смешанном списании пишутся две строки ledger с разными `balance_type`.
- **Заказы (проверено напрямую):** `assertOwner` закрывает чужой заказ для `choose`/`openContact`/`complete`/`cancel`; `assertCanBid` закрывает отклик на неопубликованный заказ, на собственный заказ и повторный отклик; `choose`/`openContact`/`complete`/`cancel` корректно блокируют заказ через `lockForUpdate()`; `cancel` возвращает только bids без открытых контактов (`Sent`/`ViewedByClient`/`Rejected`) — принятые и с обменом контактами не возвращаются, что совпадает со спекой; `complete` инкрементит `completed_orders_count` только у выбранного мастера и требует статуса `in_progress`.
- **Чат (проверено напрямую):** `ChatService::assertParticipant()` закрывает и чтение, и отправку сообщений для не-участника; `openForBid` идемпотентен и обрабатывает гонку через `UniqueConstraintViolationException`; `unread_count` считается только по входящим непрочитанным; `interlocutor` корректно обрабатывает soft-deleted участника.
- **Отзывы (проверено напрямую):** отзыв может оставить только заказчик (`abort_unless($order->client_id === $client->id)`), только на завершённый заказ, только при наличии выбранного мастера, и только один раз (проверка `exists()` + `UNIQUE(order_id)`); `StoreReportRequest::after()` проверяет существование morph-цели, запрещает жалобу на себя; morph-map (`user|order|review`) зарегистрирован в `AppServiceProvider::boot()`.
- **Гео (проверено напрямую):** `GeoMatching::distanceKm` — корректная формула Haversine; порядок аргументов `ST_MakePoint(lng, lat)` и `haversine_km(lat, lng, …)` соблюдён; bbox-префильтр делением на `max(cos(lat), 0.01)` защищён от деления на ноль; ветка pgsql использует только `base_location`/`location`, fallback — только `base_latitude`/`base_longitude`, обе требуют `whereNotNull`; `isWithinRadius` трактует мастера без базовой точки как доступного на уровне города.
- **Формат денег** — `decimal:2`-касты и `Money::format()` дают ровно `"5.00"` / `"-3.00"`; даты — ISO 8601.
- **Webhook-подпись** — `hash_equals(hash_hmac('sha256', $rawBody, $secret), $signature)`, constant-time; проверка выполняется **до** разбора тела и любых записей; сверяется привязка инвойса к провайдеру; сумма сверяется с суммой **инвойса** (защита от подмены суммы). `provider_invoice_id` — UNIQUE.
- **IDOR на кошельке и в чатах** — кошелёк берётся по `$request->user()`; `ChatService::assertParticipant()` закрывает и чтение, и отправку сообщений.
- **UUID v7** во всех 20 доменных таблицах (`HasVersion7Uuids` → `Str::uuid7()`), autoincrement только в системных (`personal_access_tokens`, `jobs`).
- **KYC** — фото только в `private_kyc` (`visibility: private`), доступ из админки через `temporaryUrl(..., +5 min)`, публичных URL на KYC нет нигде; path traversal невозможен (`kyc/{user_id}/passport_front_{uuid}.{ext}`); подмена расширения не проходит (MIME-определение).
- **OTP** — `hash_equals` (timing-safe), TTL 300 с, одноразовость, 4-значный код из `random_int`.
- **Guest Mode в Auth** — `send-otp`/`verify-otp` публичные, остальное под `auth:sanctum`; `DELETE /auth/account` присутствует.
- **PostGIS guard** — `GeoSchema::addPointColumn/dropPointColumn` no-op вне pgsql; тест `MigrationsTest.php:47-54` проверяет отсутствие PostGIS-колонок на SQLite. Все 26 миграций имеют `down()`.
- **Тесты только SQLite `:memory:`** — `driver=sqlite | db=:memory: | cache=array queue=sync session=array`; ни одного обращения к Redis/PostgreSQL/HTTP без `Http::fake()`.
- **Маршруты** — все 8 модулей зарегистрированы, у каждого свой `routes/api.php` с префиксом `api/v1`; сверено с `api-contract.md` — все эндпоинты на месте, дублей и теней нет.
- **Локализация** — `name_ru`/`name_tg` во всех каталожных таблицах, сидер даёт ru+tg для 6 городов, 5 районов, 5 корневых + 25 подкатегорий; пуш-уведомления выбирают ru/tg по локали пользователя.

**Web:**
- **Секреты** — в клиентский бандл попадают исключительно `NEXT_PUBLIC_API_URL/SITE_URL/TELEGRAM_URL`.
- **Заголовки безопасности** — `next.config.ts:3-18`: nosniff, X-Frame-Options DENY, Referrer-Policy, Permissions-Policy, HSTS, CSP.
- **XSS в JSON-LD** — `serializeJsonLd` экранирует `<` → закрытие тега невозможно (покрыто тестом); `dangerouslySetInnerHTML` используется только для JSON-LD.
- **404** — `_not-found.html` с `robots: noindex`, HTTP 404; `dynamicParams=false` + `resolve()` → неизвестные город/категория дают 404, а не пустую страницу.
- **robots.txt** — корректен: `Allow: /`, `Disallow: /api/`, ссылка на sitemap; категории и `/master` не заблокированы; все 165 URL в sitemap реально отдают 200.
- **Доступность** — label/aria у всех полей, `aria-invalid`/`aria-describedby`, `role="alert"`, combobox с `aria-activedescendant`, skip-link, контраст ≥4.5:1, alt у всех `<img>`.
- **Next.js 15** — `params` — `Promise` с `await`; `'use client'` ровно на интерактивных компонентах; гидратационных расхождений нет.
- **Бренд** — палитра ровно по AGENTS.md (hex только в `globals.css`/`layout.tsx`), Inter через `next/font` с `subsets: ["latin","cyrillic"]`, неон/glassmorphism/кислотных градиентов нет, светлая тема по умолчанию.
- **Валидация телефона** — `normalizePhone` приводит к `+992XXXXXXXXX`, расхождений с backend-regex `/^\+992\d{9}$/` нет.
- **`admin-panel/`** — 0 файлов, кода нет.

**Flutter:**
- **Пути API** — все 33 вызова сверены с роутами бэкенда, расхождений нет.
- **Токены** — `flutter_secure_storage`, Bearer-интерцептор подставляет токен и `Accept-Language` в каждый запрос; 401 → `UnauthorizedFailure` + событие logout.
- **Демо-режим** — переключается через `--dart-define=API_URL`; без него регистрируются только demo-репозитории; в боевом режиме `DemoStore` в графе зависимостей не создаётся вовсе, поэтому demo-данные не попадают в боевой `OfflineCache` (тот регистрируется только в prod-ветке).
- **Деньги** — `formatMoney`/`parseMoney` дают корректный формат `"5.00"`; `moneyFromJson`/`moneyFromJsonNullable` корректно парсят и `"5.00"`, и `null` → `0`/`null`; `rating_avg` через `@Default(0)` не роняет `toDouble()`. Demo-ledger корректно списывает бонус первым и возвращает по split.
- **Локализация** — `app_ru.arb` ↔ `app_tg.arb`: **256 ключей в каждом, расхождений нет**; сгенерированные `app_localizations_ru.dart`/`_tg.dart` совпадают по ключам; плейсхолдеры `{count}` согласованы. Захардкоженных пользовательских строк в виджетах нет. Переключение языка применяется ко всем экранам; `TgFallback*Delegate` для `tg`. Widget-тест «Локализация ru → tg» подтверждает.
- **Гостевой режим** — каталог, список мастеров и анкета открываются без авторизации; `DELETE /api/v1/auth/account` и `POST /api/v1/reports` вызываются по контракту; телефон раскрывается только после обмена контактами.
- **Маршрутизация** — `_isProtected` корректно закрывает `/order/{id}`, `/chat/`, `/report/`, `/verification`, `/wallet/topup`, `/profile/edit`; `returnTo` round-trip работает; черновик заказа гостем заполняется, публикация требует входа с возвратом на `/order/create`.
- **Тема/бренд** — Material 3, `useMaterial3: true`, primary `#2563EB`, navy `#0F172A`, amber `#F59E0B`, success `#16A34A`, тёмная тема есть, неона/glassmorphism/кислотных градиентов нет.
- **Утечек токенов/OTP в логах нет** — grep по `print(|debugPrint|developer.log` не нашёл ни одного вызова логирования.
- **Тесты (93)** покрывают реальную логику, а не смоук: Bearer/Accept-Language, разворачивание `data`, 401→событие, 402/422/429/404/500/таймаут, поведение офлайн-кэша, guest-каталог, переключение ролей, ru→tg, OTP-флоу, жалоба, цена лида, лимит 5 фото, восстановление черновика между сессиями.

---

## 9. Границы проверки (что НЕ проверено)

- **Реальное поведение на PostgreSQL 16 + PostGIS** — сервер БД на этой машине запрещён (AGENTS.md п. 1). Гонки (H1, H3, M5) и переполнение decimal (M4) доказаны **структурно** — порядком SQL и отсутствием ограничений, а не воспроизведением конкурентных транзакций. Планы запросов (`EXPLAIN`) и работа GIST-индексов не проверены.
- **Сборка Docker-образа** — `docker build` не запускался (нет Docker). Вывод C2 сделан по содержимому build-контекста и Dockerfile, а не по собранному слою.
- **Поведение под реальным прокси Railway** — эмулировано через `X-Forwarded-For`; фактические цепочки заголовков Railway не проверены.
- **Боевые форматы вебхуков** Smartpay/Alif/DC Next/Эсхата — документации провайдеров в репозитории нет, адаптеры помечены как шаблон → M2 сформулирован как класс риска.
- **Реальные Telegram Gateway / OsonSMS / S3 R2 / FCM** — HTTP-вызовы в тестах замоканы; подписи HMAC, presigned URL R2 и доставка OTP не проверялись.
- **Рендер в браузере** — вёрстка на 360–430 px, горизонтальный скролл, реальные тап-таргеты, CLS и Lighthouse не измерялись (запуск `next dev`/`flutter run` запрещён).
- **Поведение при реальном сбое API в проде** — моделировалось по коду.
- **Модуль Orders покрыт менее глубоко**, чем остальные (см. раздел 1): не проверены N+1 в `SpecialistCardResource::attachServices`, кэш каталога под нагрузкой, полный перебор вариантов `StoreOrderRequest` (согласованность `city_id`/`district_id`), поведение `RecalculateSpecialistRating` при `ReviewCreated` без `specialist_id`.

---

*Отчёт подготовлен в рамках аудита проекта Profi TJ, 27.11.2026. Правки в код не вносились.*
