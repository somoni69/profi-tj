# Аудит Profi TJ — что ещё открыто

Отчёты `audit-report-2026-11-27.md` и `audit-report-2026-12-04.md` удалены: волны 1–3 закрыты кодом и тестами. Списки закрытых находок сюда не перенесены, чтобы их не чинили второй раз.

**Дата сведения:** 07.12.2026. Бэкенд после этого коммита: `php artisan test` — 608 passed. Веб и Flutter в тот день заново не гонялись; на 04.12.2026 у них было 155 и 162 passed.

Приветственные 100 сомони отменены. Не возвращать `creditWelcomeBonus`, `bonus_grant` и тексты «получи 100 сомони».

## Закрыто и не трогать

Деньги и рефанды, утечки ПДн до обмена контактами, rate limit, оракулы 403/404, пагинация, `.dockerignore` и пины образов, демо-анкеты лендинга при живом API, роли админки, телефон и адрес заказа у модератора, `profi:make-admin {phone} {--role=admin|moderator}`, русские ошибки валидации (`php_backend/lang/ru`). API всегда на `ru`. `Accept-Language: tg` тексты валидации не переключает.

`UPDATE users SET is_admin = 1` прав не даёт. Роль пишется в `users.role`.

## Осталось

1. **Эквайринг.** Адаптеры Smartpay, Alif, DC Next и Эсхата — шаблон подписи. `PAYMENTS_MODE=template`: пополнение и вебхук отвечают 503, деньги не двигаются. `live` включать только после документации банка.
2. **Жалобы.** Потолок на объект (15/сутки) и на пользователя не зависит от подмены IP. Счётчик на самом лендинге по-прежнему в памяти процесса: на нескольких инстансах он свой, бэкенд остаётся общим ограничителем. Для лидов на лендинге тот же память-лимит, 5 за 10 минут.
3. **Просмотр откликов в приложении.** Отметка «клиент просмотрел» — отдельный `POST /orders/{id}/bids/viewed`. Если запрос не ушёл офлайн, мастер увидит это при следующем открытии заказа клиентом. На деньги не влияет.
4. **Сторы.** Релизные сборки Flutter (`flutter build ipa`, `flutter build appbundle`) и выкладка в TestFlight / Google Play ещё не сделаны. Боевые push FCM/APNs на устройстве — тот же открытый пункт roadmap, сессия 5.4.

## Чек-лист, когда сервер поднимают на другой машине

1. `php artisan migrate` на боевой БД: `users.role` (backfill `is_admin → admin`), `idempotency_records.operation`. Колонка `users.phone` уже nullable; удалённый аккаунт хранит `phone = null`.
2. Railway: лимиты из `config/profi.php` и `PAYMENTS_MODE=template`. Схема сервисов — [railway-backend.md](railway-backend.md), не черновик Dockerfile в `ROADMAP.md` §6.
3. Vercel: `NEXT_PUBLIC_API_URL`, `NEXT_PUBLIC_TRUSTED_IP_HEADER=x-vercel-forwarded-for`.
4. `OTP_FIXED_CODE` в production не задавать. `SESSION_SECURE_COOKIE=true`. Сборка образа — BuildKit.
