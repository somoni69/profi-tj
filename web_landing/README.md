# Profi TJ — веб-лендинг

SEO-лендинг маркетплейса мастеров Таджикистана: публичные страницы
`/[city]/[categorySlug]` и `/specialists/[id]`, промо-регистрация мастеров
`/master` (лиды → `POST /api/leads` → бэкенд), жалобы гостя
(`/report` → `POST /api/report` → `POST {API}/api/v1/reports`).

## Стек

Next.js 15 (App Router, Turbopack), TypeScript strict, Tailwind v4, Vitest.
Бэкенд — Laravel (`../php_backend`), контракт — `../docs/api-contract.md`.

## Запуск

```bash
npm ci
npm run dev        # http://localhost:3000
npx vitest run     # тесты (контракт каталога, SEO, формы, API-слой)
npm run build      # SSG/ISR-сборка
```

## Режимы данных

- **Demo (по умолчанию):** без `NEXT_PUBLIC_API_URL` страницы рендерятся из
  `src/lib/demo-data.ts` с пометкой «Пример анкеты». Демо-анкеты **не**
  попадают в JSON-LD Person/рейтинги и sitemap (аудит H4).
- **API:** с `NEXT_PUBLIC_API_URL` данные берутся из Laravel
  (`GET /catalog/*`, `GET /specialists` — все страницы пагинации).
  При недоступном API реальные анкеты отдают 503, а не soft-404 (M21).
  Каталог догружается до `meta.last_page`, но не более 20 страниц за выборку:
  если анкет больше, страница честно показывает «показаны первые N из M»
  (`TruncationNotice`), молчаливого обрезания нет.

## Переменные окружения

| Переменная | Назначение |
|---|---|
| `NEXT_PUBLIC_API_URL` | База Laravel API, напр. `https://api.profi.tj` (пусто → demo) |
| `NEXT_PUBLIC_SITE_URL` | Канонический домен для SEO/sitemap |
| `NEXT_PUBLIC_TELEGRAM_URL` | Ссылка на Telegram для `/master` до запуска сервиса |
| `NEXT_PUBLIC_MEDIA_URL` | Домен публичных медиа (whitelist для `next/image`) |
| `NEXT_PUBLIC_TRUSTED_IP_HEADER` | Заголовок оператора платформы с IP клиента (напр. `x-vercel-forwarded-for`). Пусто → IP в бэкенд не форвардится, лимиты `/api/leads` и `/api/report` считаются по IP прокси |
| `UPSTASH_REDIS_REST_URL` | Upstash Redis REST URL: распределённый burst-лимит `/api/leads` и `/api/report` на все serverless-инстансы. Пусто → счётчик в памяти процесса. Серверная переменная, не NEXT_PUBLIC_ |
| `UPSTASH_REDIS_REST_TOKEN` | Токен Upstash Redis REST (секрет). Пусто → лимит в памяти процесса |

## Жалобы (гость, без авторизации)

- Кнопка «Пожаловаться на анкету» — на каждой странице `/specialists/[id]`,
  ведёт на `/report?type=user&id=<uuid>`.
- `/report` — форма без телефона и логина: тип объекта, причина
  (`spam|fraud|abuse|other`), комментарий (≤ 2000 символов).
- `POST /api/report` (route handler) валидирует payload, ограничивает тело
  16 КБ, режет частоту (5 жалоб / 10 мин на IP, `lib/rate-limit`: память
  процесса или распределённый счётчик при заданном Upstash REST),
  ловит ботов honeypot-полем и проксирует нормализованную жалобу на
  `POST {API}/api/v1/reports`. Без `NEXT_PUBLIC_API_URL` отвечает 503 —
  модерации без бэкенда нет.

## Каталог

`src/lib/catalog.ts` синхронизирован с сидером бэкенда
(`TajikistanCatalogSeeder`). Источник правды — бэкенд; fixture
`src/lib/__tests__/fixtures/backend-catalog.json` генерируется
`php artisan catalog:export`, расхождения ловят контрактные тесты
с обеих сторон (vitest + Pest `CatalogContractTest`).

## SEO

- SSG + ISR (`revalidate = 3600`): новые мастера появляются без редеплоя.
- JSON-LD: `ProfessionalService` + `ItemList` + `BreadcrumbList` на
  страницах категорий, `Person` — только для реальных анкет.
- og:image (`/brand/og_image.png`) объявлен в метаданных каждой страницы:
  Next.js shallow-merge заменяет `openGraph` целиком, поэтому картинку
  нельзя оставить только в `layout`.
- Локализация страниц — только ru: tg-версий нет, поэтому hreflang ru/tg
  не объявляется (несуществующая альтернатива — ложный сигнал поисковику).
- Год в футере рендерится на клиенте (`CurrentYear`): в статику год не
  запекается, поэтому после 1 января страница не показывает прошлый год.