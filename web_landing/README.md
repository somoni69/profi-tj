# Profi TJ — веб-лендинг

SEO-лендинг маркетплейса мастеров Таджикистана: публичные страницы
`/[city]/[categorySlug]` и `/specialists/[id]`, промо-регистрация мастеров
`/master` (лиды → `POST /api/leads` → бэкенд).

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

## Переменные окружения

| Переменная | Назначение |
|---|---|
| `NEXT_PUBLIC_API_URL` | База Laravel API, напр. `https://api.profi.tj` (пусто → demo) |
| `NEXT_PUBLIC_SITE_URL` | Канонический домен для SEO/sitemap |
| `NEXT_PUBLIC_TELEGRAM_URL` | Ссылка на Telegram для `/master` до запуска сервиса |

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
- hreflang ru/tg, og:image на каждой странице.