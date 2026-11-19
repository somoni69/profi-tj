/**
 * Типизированный API-клиент по docs/api-contract.md.
 *
 * baseUrl — из NEXT_PUBLIC_API_URL. Если не задан или запрос упал,
 * функции возвращают demo-данные с source: "demo" (UI помечает их
 * как «Примеры анкет — сервис запускается»).
 */

import { getApiBaseUrl } from "./config";
import {
  demoCategories,
  demoCities,
  getDemoSpecialist,
  getDemoSpecialists,
} from "./demo-data";
import type {
  ApiResult,
  Category,
  City,
  LeadSubmitResult,
  MasterLead,
  Paginated,
  SpecialistCard,
  SpecialistProfile,
} from "./types";

const REQUEST_TIMEOUT_MS = 6000;

async function request<T>(path: string, init?: RequestInit): Promise<T> {
  const base = getApiBaseUrl();
  if (!base) throw new Error("API baseUrl не задан");

  const response = await fetch(`${base}/api/v1${path}`, {
    ...init,
    headers: {
      Accept: "application/json",
      "Accept-Language": "ru",
      ...(init?.headers ?? {}),
    },
    signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
  });
  if (!response.ok) {
    throw new Error(`API ${response.status}: ${path}`);
  }
  const body = (await response.json()) as { data: T };
  return body.data;
}

function flattenCategories(tree: Category[]): Category[] {
  return tree.flatMap((category) => [category, ...flattenCategories(category.children)]);
}

export async function getCategories(): Promise<ApiResult<Category[]>> {
  if (getApiBaseUrl()) {
    try {
      return { data: await request<Category[]>("/catalog/categories"), source: "api" };
    } catch {
      // fallback на demo ниже
    }
  }
  return { data: demoCategories(), source: "demo" };
}

export async function getCities(): Promise<ApiResult<City[]>> {
  if (getApiBaseUrl()) {
    try {
      return { data: await request<City[]>("/catalog/cities"), source: "api" };
    } catch {
      // fallback на demo ниже
    }
  }
  return { data: demoCities(), source: "demo" };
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
  if (getApiBaseUrl()) {
    try {
      const params = new URLSearchParams();
      if (filter.categorySlug || filter.citySlug) {
        // Контракт принимает category_id/city_id (UUID) — резолвим слаги через каталог API.
        const [categories, cities] = await Promise.all([
          request<Category[]>("/catalog/categories"),
          request<City[]>("/catalog/cities"),
        ]);
        if (filter.categorySlug) {
          const category = flattenCategories(categories).find(
            (c) => c.slug === filter.categorySlug,
          );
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
      const payload = await request<Paginated<SpecialistCard> | SpecialistCard[]>(
        `/specialists${query ? `?${query}` : ""}`,
      );
      const list = Array.isArray(payload) ? payload : payload.data;
      return { data: list, source: "api" };
    } catch {
      // fallback на demo ниже
    }
  }
  return {
    data: getDemoSpecialists({ citySlug: filter.citySlug, categorySlug: filter.categorySlug }),
    source: "demo",
  };
}

export async function getSpecialist(
  id: string,
): Promise<ApiResult<SpecialistProfile | null>> {
  if (getApiBaseUrl()) {
    try {
      return { data: await request<SpecialistProfile>(`/specialists/${id}`), source: "api" };
    } catch {
      // fallback на demo ниже
    }
  }
  return { data: getDemoSpecialist(id) ?? null, source: "demo" };
}

/**
 * Отправка заявки мастера на бэкенд.
 * ВНИМАНИЕ интегратору: эндпоинт POST /api/v1/leads пока НЕ описан
 * в api-contract.md — согласовать с агентом D (Orders) или A (core).
 * Ожидаемый контракт: 201/200 на успех, тело — MasterLead (JSON).
 */
export async function submitLead(lead: MasterLead): Promise<LeadSubmitResult> {
  const base = getApiBaseUrl();
  if (!base) {
    return { status: "not_launched" };
  }
  try {
    const response = await fetch(`${base}/api/v1/leads`, {
      method: "POST",
      headers: { "Content-Type": "application/json", Accept: "application/json" },
      body: JSON.stringify(lead),
      signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
    });
    if (!response.ok) {
      return { status: "error", message: `Бэкенд ответил ${response.status}` };
    }
    return { status: "submitted" };
  } catch (error) {
    return {
      status: "error",
      message: error instanceof Error ? error.message : "Не удалось связаться с сервером",
    };
  }
}