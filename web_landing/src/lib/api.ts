/**
 * Типизированный API-клиент по docs/api-contract.md.
 *
 * baseUrl — из NEXT_PUBLIC_API_URL. Если переменная НЕ задана — работаем на
 * demo-данных (source: "demo", UI помечает их как примеры).
 *
 * Если переменка задана, но API недоступен или отвечает ошибкой — ошибка
 * пробрасывается наверх: подменять реальные данные вымышленными нельзя
 * (аудит W-H1), иначе ISR кэширует фейковых мастеров с галочкой
 * «Проверено» на час.
 */

import { cache } from "react";
import { getApiBaseUrl, isAllowedMediaUrl, isUuid, isValidIp, siteServerHeaders } from "./config";
import { getDemoSpecialist, getDemoSpecialists } from "./demo-data";
import { UI_LOCALE } from "./i18n";
import type {
  ApiResult,
  Category,
  City,
  ClientRequest,
  LeadSubmitResult,
  MasterLead,
  Paginated,
  PaginationTruncation,
  SpecialistCard,
  SpecialistProfile,
} from "./types";

const REQUEST_TIMEOUT_MS = 6000;
const CATALOG_TTL_MS = 60_000;

/**
 * Потолок страниц каталога за одну выборку: 20 страниц × 20 записей = 400 анкет.
 * Дальше — явное усечение с пометкой в UI (PaginationTruncation), а не
 * молчаливая потеря анкет (аудит W-L4).
 */
export const MAX_SPECIALIST_PAGES = 20;

/** Ошибка API с кодом ответа: 404 отличаем от сетевого сбоя. */
export class ApiError extends Error {
  constructor(
    public readonly status: number,
    message: string,
  ) {
    super(message);
    this.name = "ApiError";
  }
}

async function requestBody<T>(path: string, init?: RequestInit, locale: string = UI_LOCALE): Promise<T> {
  const base = getApiBaseUrl();
  if (!base) throw new Error("API baseUrl не задан");

  const response = await fetch(`${base}/api/v1${path}`, {
    ...init,
    headers: {
      Accept: "application/json",
      "Accept-Language": locale,
      ...siteServerHeaders(),
      ...(init?.headers ?? {}),
    },
    signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
  });
  if (!response.ok) {
    throw new ApiError(response.status, `API ${response.status}: ${path}`);
  }
  return (await response.json()) as T;
}

async function request<T>(path: string, init?: RequestInit, locale: string = UI_LOCALE): Promise<T> {
  const body = await requestBody<{ data: T }>(path, init, locale);
  return body.data;
}

function flattenCategories(tree: Category[]): Category[] {
  return tree.flatMap((category) => [category, ...flattenCategories(category.children)]);
}

/** Каталог кэшируется на минуту: ISR пересобирает сотни страниц подряд. */
let catalogCache: { at: number; base: string; categories: Category[]; cities: City[] } | null = null;
/** Пока запрос в полёте, параллельные вызовы ждут его, а не бьют в API ещё раз. */
let catalogInflight: { base: string; promise: Promise<{ categories: Category[]; cities: City[] }> } | null =
  null;

async function loadCatalog(): Promise<{ categories: Category[]; cities: City[] }> {
  const base = getApiBaseUrl() ?? "";
  if (catalogCache && catalogCache.base === base && Date.now() - catalogCache.at < CATALOG_TTL_MS) {
    return catalogCache;
  }
  if (catalogInflight && catalogInflight.base === base) {
    return catalogInflight.promise;
  }

  const promise = (async () => {
    const [categories, cities] = await Promise.all([
      request<Category[]>("/catalog/categories"),
      request<City[]>("/catalog/cities"),
    ]);
    catalogCache = { at: Date.now(), base, categories, cities };
    return { categories, cities };
  })();
  catalogInflight = { base, promise };

  try {
    return await promise;
  } finally {
    if (catalogInflight?.promise === promise) catalogInflight = null;
  }
}

export interface SpecialistFilter {
  citySlug?: string;
  categorySlug?: string;
  q?: string;
  sort?: "rating" | "experience";
}

export async function getSpecialists(
  filter: SpecialistFilter = {},
): Promise<ApiResult<SpecialistCard[]>> {
  if (!getApiBaseUrl()) {
    return {
      data: getDemoSpecialists({ citySlug: filter.citySlug, categorySlug: filter.categorySlug }),
      source: "demo",
    };
  }

  const params = new URLSearchParams();
  if (filter.categorySlug || filter.citySlug) {
    // Контракт принимает category_id/city_id (UUID) — резолвим слаги через каталог API.
    const { categories, cities } = await loadCatalog();
    if (filter.categorySlug) {
      const category = flattenCategories(categories).find((c) => c.slug === filter.categorySlug);
      if (!category) return { data: [], source: "api" };
      params.set("category_id", category.id);
    }
    if (filter.citySlug) {
      const city = cities.find((c) => c.slug === filter.citySlug);
      if (!city) return { data: [], source: "api" };
      params.set("city_id", city.id);
    }
  }
  if (filter.q) params.set("q", filter.q);
  if (filter.sort) params.set("sort", filter.sort);
  const query = params.toString();
  const suffix = query ? `?${query}` : "";
  const payload = await requestBody<Paginated<SpecialistCard> | SpecialistCard[]>(
    `/specialists${suffix}`,
  );
  let list = Array.isArray(payload) ? payload : payload.data;
  // SSG запекает список намертво: собираем ВСЕ страницы, а не первые
  // 20 записей (аудит H8). Потолок страниц — защита от аномалий
  // (бесконечная пагинация, тысячи анкет) и от лишних запросов при сборке.
  const meta = Array.isArray(payload) ? undefined : payload.meta;
  let truncated: PaginationTruncation | undefined;
  if (meta && meta.last_page > 1) {
    const lastPage = Math.min(meta.last_page, MAX_SPECIALIST_PAGES);
    for (let page = 2; page <= lastPage; page++) {
      const next = await requestBody<Paginated<SpecialistCard>>(
        `/specialists${suffix}${query ? "&" : "?"}page=${page}`,
      );
      list = [...list, ...next.data];
    }
    // Усечение не молчаливое: если каталог не поместился в потолок —
    // сообщаем наружу, сколько показали и сколько есть всего (аудит W-L4).
    if (meta.last_page > MAX_SPECIALIST_PAGES) {
      truncated = {
        shown: list.length,
        total: meta.total ?? list.length,
        loadedPages: lastPage,
        lastPage: meta.last_page,
      };
    }
  }
  return { data: list, source: "api", truncated };
}

/** Мастера города целиком: одна выборка на все страницы категорий города. */
const cityCache = new Map<string, { at: number; promise: Promise<ApiResult<SpecialistCard[]>> }>();

function loadCitySpecialists(citySlug: string): Promise<ApiResult<SpecialistCard[]>> {
  const key = `${getApiBaseUrl()}|${citySlug}`;
  const cached = cityCache.get(key);
  if (cached && Date.now() - cached.at < CATALOG_TTL_MS) return cached.promise;

  const promise = getSpecialists({ citySlug, sort: "rating" });
  cityCache.set(key, { at: Date.now(), promise });
  // Сбой не кэшируем: следующая страница должна попробовать снова.
  promise.catch(() => {
    if (cityCache.get(key)?.promise === promise) cityCache.delete(key);
  });
  return promise;
}

/**
 * Мастера для страницы /[city]/[categorySlug].
 *
 * Сборка рендерит все города × категории подряд. Запрос на каждую страницу
 * упирался в общий лимит API (60/мин на IP), и сборка падала с 429. Поэтому
 * берём город одним запросом, а категорию отбираем здесь — по тому же правилу,
 * что бэкенд (withRelatives): сама категория, её родитель и подкатегории.
 */
export async function getCategoryPageSpecialists(
  citySlug: string,
  categorySlug: string,
): Promise<ApiResult<SpecialistCard[]>> {
  if (!getApiBaseUrl()) return getSpecialists({ citySlug, categorySlug });

  const { categories } = await loadCatalog();
  const category = flattenCategories(categories).find((c) => c.slug === categorySlug);
  if (!category) return { data: [], source: "api" };

  const city = await loadCitySpecialists(citySlug);
  // Город не поместился в потолок страниц: отбор по неполному списку потерял бы
  // анкеты, поэтому фильтрует бэкенд.
  if (city.truncated) return getSpecialists({ citySlug, categorySlug, sort: "rating" });

  const ids = new Set([category.id, category.parent_id, ...category.children.map((c) => c.id)]);
  return {
    data: city.data.filter((card) => card.services.some((s) => ids.has(s.category_id))),
    source: "api",
  };
}

/**
 * cache(): generateMetadata и сама страница берут анкету одним запросом.
 * Встроенная мемоизация fetch здесь не работает — её отключает `signal`.
 */
export const getSpecialist = cache(async function getSpecialist(
  id: string,
): Promise<ApiResult<SpecialistProfile | null>> {
  if (!getApiBaseUrl()) {
    return { data: getDemoSpecialist(id) ?? null, source: "demo" };
  }

  // Не-UUID в пути → идти в API нельзя: это и path traversal в URL бэкенда,
  // и мусор в ISR-кэше (аудит W-M4).
  if (!isUuid(id)) {
    return { data: null, source: "api" };
  }

  try {
    return {
      data: await request<SpecialistProfile>(`/specialists/${encodeURIComponent(id)}`),
      source: "api",
    };
  } catch (error) {
    // 404 — реальный «нет такого мастера»; сетевой сбой пробрасываем дальше.
    if (error instanceof ApiError && error.status === 404) {
      return { data: null, source: "api" };
    }
    throw error;
  }
});

/**
 * Принимает ли сервис оплату (GET /plans, payments_enabled). null — неизвестно:
 * демо-режим или сбой. Из-за одной строки о платеже страница мастера не падает.
 */
export async function getPaymentsEnabled(): Promise<boolean | null> {
  if (!getApiBaseUrl()) return null;
  try {
    const plans = await request<{ payments_enabled?: unknown }>("/plans");
    return typeof plans.payments_enabled === "boolean" ? plans.payments_enabled : null;
  } catch {
    return null;
  }
}

/**
 * Отправка заявки мастера на бэкенд (POST /api/v1/leads, api-contract.md §Specialist).
 * clientIp — IP из доверенного источника платформы (см. getTrustedClientIp).
 * Если он не задан или некорректен, заголовок с IP не уходит вовсе.
 * Коды 422/429 пробрасываются как есть (вместе с Retry-After).
 */
export function submitLead(lead: MasterLead, clientIp?: string): Promise<LeadSubmitResult> {
  return postForm("/leads", lead, clientIp);
}

/** Заявка заказчика (POST /api/v1/requests, api-contract.md §Orders). */
export function submitClientRequest(
  clientRequest: ClientRequest,
  clientIp?: string,
): Promise<LeadSubmitResult> {
  return postForm("/requests", clientRequest, clientIp);
}

async function postForm(
  path: string,
  payload: unknown,
  clientIp?: string,
): Promise<LeadSubmitResult> {
  const base = getApiBaseUrl();
  if (!base) {
    return { status: "not_launched" };
  }
  try {
    const headers: Record<string, string> = {
      "Content-Type": "application/json",
      Accept: "application/json",
      ...siteServerHeaders(clientIp),
    };
    if (isValidIp(clientIp)) {
      headers["X-Forwarded-For"] = clientIp as string;
    }

    const response = await fetch(`${base}/api/v1${path}`, {
      method: "POST",
      headers,
      body: JSON.stringify(payload),
      signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
    });
    if (!response.ok) {
      const body: { message?: string } | null = await response.json().catch(() => null);
      const status = response.status;
      // Текст бэкенда показываем только для клиентских ошибок (422/429).
      // Для 5xx наружу уходит фиксированный текст: при APP_DEBUG в сообщении
      // могут быть стектрейс, SQL и пути (аудит W-M3).
      const message =
        status === 422 || status === 429
          ? (body?.message ?? "Проверьте поля формы")
          : "Сервис временно недоступен. Попробуйте позже.";
      return {
        status: "error",
        message,
        httpStatus: status,
        retryAfter: response.headers.get("Retry-After") ?? undefined,
      };
    }
    return { status: "submitted" };
  } catch {
    return {
      status: "error",
      message: "Не удалось связаться с сервером. Попробуйте ещё раз.",
    };
  }
}

export { isAllowedMediaUrl };
