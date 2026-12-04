import { afterEach, describe, expect, it, vi } from "vitest";
import {
  getCategories,
  getCities,
  getSpecialist,
  getSpecialists,
  submitLead,
} from "@/lib/api";
import { DEMO_SPECIALISTS } from "@/lib/demo-data";
import type { MasterLead } from "@/lib/types";

const LEAD: MasterLead = {
  name: "Далер",
  phone: "+992901234567",
  city_slug: "dushanbe",
  category_slug: "santekhniki",
  experience_years: 5,
};

function jsonResponse(data: unknown, ok = true, status = 200) {
  return { ok, status, json: async () => ({ data }), headers: new Headers() } as unknown as Response;
}

afterEach(() => {
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
});

describe("api: demo-режим без NEXT_PUBLIC_API_URL", () => {
  it("getSpecialists возвращает demo-анкеты с source=demo", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");
    const result = await getSpecialists({ citySlug: "dushanbe", categorySlug: "santekhniki" });
    expect(result.source).toBe("demo");
    expect(result.data.length).toBeGreaterThan(0);
    expect(result.data.map((specialist) => specialist.name)).toContain("Далер Рахимов");
    // только мастера нужного города
    for (const specialist of result.data) {
      expect(specialist.city.slug).toBe("dushanbe");
    }
  });

  it("demo-фильтр по корневой категории раскрывает подкатегории", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");
    const result = await getSpecialists({ citySlug: "dushanbe", categorySlug: "remont-bytovoy-tehniki" });
    expect(result.source).toBe("demo");
    const names = result.data.map((specialist) => specialist.name);
    expect(names).toContain("Рустам Аминов");
    expect(names).toContain("Сергей Иванов");
  });

  it("demo-анкеты отсортированы по рейтингу и помечены как вымышленные (8–12 штук)", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");
    expect(DEMO_SPECIALISTS.length).toBeGreaterThanOrEqual(8);
    expect(DEMO_SPECIALISTS.length).toBeLessThanOrEqual(12);
    const result = await getSpecialists();
    const ratings = result.data.map((specialist) => Number(specialist.rating_avg));
    expect([...ratings].sort((a, b) => b - a)).toEqual(ratings);
  });

  it("getCategories/getCities отдают каталог, идентичный сидеру", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");
    const categories = await getCategories();
    expect(categories.source).toBe("demo");
    expect(categories.data).toHaveLength(5);
    expect(categories.data[0].slug).toBe("santehnika-i-elektrika");
    expect(categories.data[0].children[0].lead_price_tjs).toBe("5.00");
    const cities = await getCities();
    expect(cities.source).toBe("demo");
    expect(cities.data).toHaveLength(6);
    expect(cities.data[0].districts).toHaveLength(5);
  });

  it("getSpecialist находит demo-анкету по id и возвращает null для неизвестного", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");
    const found = await getSpecialist(DEMO_SPECIALISTS[0].id);
    expect(found.source).toBe("demo");
    expect(found.data?.name).toBe("Далер Рахимов");
    expect(found.data?.reviews.length).toBeGreaterThan(0);
    const missing = await getSpecialist("no-such-id");
    expect(missing.data).toBeNull();
  });

  it("submitLead честно отвечает not_launched и не ходит в сеть", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);
    const result = await submitLead(LEAD);
    expect(result.status).toBe("not_launched");
    expect(fetchMock).not.toHaveBeenCalled();
  });
});

describe("api: при заданном API ошибка не прячется под demo-данные", () => {
  it("сетевая ошибка пробрасывается наверх (фейков не подставляем)", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new Error("ECONNREFUSED")));
    await expect(
      getSpecialists({ citySlug: "dushanbe", categorySlug: "klining" }),
    ).rejects.toThrow();
  });

  it("HTTP 500 пробрасывается наверх (фейков не подставляем)", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(jsonResponse(null, false, 500)));
    await expect(getCategories()).rejects.toThrow();
    await expect(getCities()).rejects.toThrow();
  });

  it("getSpecialist на 404 отдаёт null, сетевой сбой пробрасывает", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(jsonResponse(null, false, 404)));
    const missing = await getSpecialist("018f5a10-7c2a-7a11-8b01-000000000001");
    expect(missing.data).toBeNull();
    expect(missing.source).toBe("api");
  });

  it("getSpecialist не ходит в API с не-UUID (path traversal в URL бэкенда)", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);
    const result = await getSpecialist("../../admin/users");
    expect(result.data).toBeNull();
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("submitLead при ошибке сети возвращает error, а не фейковый успех", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new Error("timeout")));
    const result = await submitLead(LEAD);
    expect(result.status).toBe("error");
  });

  it("submitLead не раскрывает текст бэкенда при 5xx", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: false,
        status: 500,
        json: async () => ({ message: "SQLSTATE[42P01]: relation orders does not exist" }),
        headers: new Headers(),
      }),
    );
    const result = await submitLead(LEAD);
    expect(result.status).toBe("error");
    expect(result.message).toBe("Сервис временно недоступен. Попробуйте позже.");
    expect(result.message).not.toContain("SQLSTATE");
  });
});

describe("api: реальный бэкенд при заданном NEXT_PUBLIC_API_URL", () => {
  it("getCategories возвращает данные API с source=api", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj/");
    const apiTree = [{ id: "uuid-1", slug: "klining", children: [] }];
    const fetchMock = vi.fn().mockResolvedValue(jsonResponse(apiTree));
    vi.stubGlobal("fetch", fetchMock);
    const result = await getCategories();
    expect(result.source).toBe("api");
    expect(result.data).toEqual(apiTree);
    expect(fetchMock.mock.calls[0][0]).toBe("https://api.example.tj/api/v1/catalog/categories");
  });

  it("getSpecialists резолвит слаги в category_id/city_id через каталог API", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn().mockImplementation((url: string) => {
      if (url.includes("/catalog/categories")) {
        return Promise.resolve(
          jsonResponse([{ id: "cat-uuid", slug: "santekhniki", children: [] }]),
        );
      }
      if (url.includes("/catalog/cities")) {
        return Promise.resolve(jsonResponse([{ id: "city-uuid", slug: "dushanbe" }]));
      }
      return Promise.resolve({
        ok: true,
        status: 200,
        json: async () => ({
          data: [{ id: "s1", name: "API Мастер" }],
          meta: { current_page: 1, last_page: 1, per_page: 20, total: 1 },
        }),
        headers: new Headers(),
      });
    });
    vi.stubGlobal("fetch", fetchMock);
    const result = await getSpecialists({ citySlug: "dushanbe", categorySlug: "santekhniki" });
    expect(result.source).toBe("api");
    expect(result.data[0].name).toBe("API Мастер");
    const specialistsUrl = fetchMock.mock.calls.at(-1)![0] as string;
    expect(specialistsUrl).toContain("category_id=cat-uuid");
    expect(specialistsUrl).toContain("city_id=city-uuid");
  });

  it("getSpecialists собирает все страницы пагинации, а не первые 20 (H8)", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const page = (ids: string[], current: number) => ({
      ok: true,
      status: 200,
      json: async () => ({
        data: ids.map((id) => ({ id })),
        meta: { current_page: current, last_page: 2, per_page: 20, total: 2 },
      }),
      headers: new Headers(),
    });
    const fetchMock = vi.fn().mockImplementation((url: string) =>
      Promise.resolve(url.includes("page=2") ? page(["s2"], 2) : page(["s1"], 1)),
    );
    vi.stubGlobal("fetch", fetchMock);

    const result = await getSpecialists({});

    expect(result.source).toBe("api");
    expect(result.data.map((s) => s.id)).toEqual(["s1", "s2"]);
    // Полный список — усечения нет.
    expect(result.truncated).toBeUndefined();
  });

  it("getSpecialists догружает пагинацию до последней страницы (W-L4)", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn().mockImplementation((url: string) => {
      const current = Number(new URL(url).searchParams.get("page") ?? "1");
      return Promise.resolve({
        ok: true,
        status: 200,
        json: async () => ({
          data: [{ id: `s${current}` }],
          meta: { current_page: current, last_page: 3, per_page: 20, total: 3 },
        }),
        headers: new Headers(),
      });
    });
    vi.stubGlobal("fetch", fetchMock);

    const result = await getSpecialists({});

    expect(result.data.map((s) => s.id)).toEqual(["s1", "s2", "s3"]);
    expect(fetchMock).toHaveBeenCalledTimes(3);
    expect(result.truncated).toBeUndefined();
  });

  it("getSpecialists помечает усечение, когда страниц больше потолка (W-L4)", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn().mockImplementation((url: string) => {
      const current = Number(new URL(url).searchParams.get("page") ?? "1");
      return Promise.resolve({
        ok: true,
        status: 200,
        json: async () => ({
          // Страница на 20 записей (per_page контракта).
          data: Array.from({ length: 20 }, (_, index) => ({ id: `s${current}-${index}` })),
          meta: { current_page: current, last_page: 50, per_page: 20, total: 1000 },
        }),
        headers: new Headers(),
      });
    });
    vi.stubGlobal("fetch", fetchMock);

    const result = await getSpecialists({});

    // Молчаливого обрезания больше нет: UI получает признак усечения.
    expect(result.truncated).toEqual({
      shown: 400,
      total: 1000,
      loadedPages: 20,
      lastPage: 50,
    });
    expect(result.data).toHaveLength(400);
    expect(fetchMock).toHaveBeenCalledTimes(20);
  });

  it("submitLead проксирует на POST /api/v1/leads и возвращает submitted", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn().mockResolvedValue(jsonResponse({ id: "lead-1" }, true, 201));
    vi.stubGlobal("fetch", fetchMock);
    const result = await submitLead(LEAD);
    expect(result.status).toBe("submitted");
    const [url, init] = fetchMock.mock.calls[0];
    expect(url).toBe("https://api.example.tj/api/v1/leads");
    expect(init.method).toBe("POST");
    expect(JSON.parse(init.body)).toEqual(LEAD);
  });

  it("submitLead пробрасывает 422 бэкенда с сообщением, а не маскирует под 502", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: false,
        status: 422,
        json: async () => ({ message: "Выбранная категория не существует." }),
        headers: new Headers(),
      }),
    );
    const result = await submitLead(LEAD);
    expect(result.status).toBe("error");
    expect(result.httpStatus).toBe(422);
    expect(result.message).toBe("Выбранная категория не существует.");
  });

  it("submitLead пробрасывает 429 и Retry-After", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: false,
        status: 429,
        json: async () => ({ message: "Слишком много заявок. Попробуйте завтра." }),
        headers: new Headers({ "Retry-After": "3600" }),
      }),
    );
    const result = await submitLead(LEAD);
    expect(result.status).toBe("error");
    expect(result.httpStatus).toBe(429);
    expect(result.retryAfter).toBe("3600");
  });

  it("submitLead форвардит только валидный IP, иначе заголовка нет", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn().mockResolvedValue(jsonResponse({ id: "lead-1" }, true, 201));
    vi.stubGlobal("fetch", fetchMock);

    await submitLead(LEAD, "203.0.113.10");
    const [, init] = fetchMock.mock.calls[0];
    expect(init.headers["X-Forwarded-For"]).toBe("203.0.113.10");

    // Не IP (например, мусор из заголовка) — заголовок не уходит вовсе.
    fetchMock.mockClear();
    await submitLead(LEAD, "не-ip");
    const [, initWithoutIp] = fetchMock.mock.calls[0];
    expect(initWithoutIp.headers["X-Forwarded-For"]).toBeUndefined();
  });
});