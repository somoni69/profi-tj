import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

const CATEGORY = {
  id: "018f5a10-7c2a-7a11-8b01-0000000000c1",
  slug: "santekhniki",
  name_ru: "Сантехники",
  name_tg: "Сантехникҳо",
  children: [],
};

const CITY = {
  id: "018f5a10-7c2a-7a11-8b01-0000000000d1",
  slug: "dushanbe",
  name_ru: "Душанбе",
  name_tg: "Душанбе",
};

function jsonResponse(body: unknown) {
  return {
    ok: true,
    status: 200,
    json: async () => body,
    headers: new Headers(),
  } as unknown as Response;
}

function countByPath(fetchMock: ReturnType<typeof vi.fn>, needle: string): number {
  return fetchMock.mock.calls.filter(([input]) => String(input).includes(needle)).length;
}

beforeEach(() => {
  vi.resetModules();
  vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
});

afterEach(() => {
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
});

describe("loadCatalog: параллельные вызовы не бьют в API дважды", () => {
  it("десять одновременных getSpecialists делают один запрос каталога", async () => {
    const fetchMock = vi.fn(async (input: RequestInfo | URL) => {
      const url = String(input);
      if (url.includes("/catalog/categories")) return jsonResponse({ data: [CATEGORY] });
      if (url.includes("/catalog/cities")) return jsonResponse({ data: [CITY] });
      return jsonResponse({ data: [], meta: { last_page: 1, total: 0 } });
    });
    vi.stubGlobal("fetch", fetchMock);

    const { getSpecialists } = await import("@/lib/api");
    await Promise.all(
      Array.from({ length: 10 }, () =>
        getSpecialists({ citySlug: "dushanbe", categorySlug: "santekhniki" }),
      ),
    );

    expect(countByPath(fetchMock, "/catalog/categories")).toBe(1);
    expect(countByPath(fetchMock, "/catalog/cities")).toBe(1);
  });

  it("после неудачи каталог не залипает в in-flight состоянии", async () => {
    let failFirst = true;
    const fetchMock = vi.fn(async (input: RequestInfo | URL) => {
      const url = String(input);
      if (url.includes("/catalog/categories")) {
        if (failFirst) throw new Error("ECONNREFUSED");
        return jsonResponse({ data: [CATEGORY] });
      }
      if (url.includes("/catalog/cities")) return jsonResponse({ data: [CITY] });
      return jsonResponse({ data: [], meta: { last_page: 1, total: 0 } });
    });
    vi.stubGlobal("fetch", fetchMock);

    const { getSpecialists } = await import("@/lib/api");
    await expect(
      getSpecialists({ citySlug: "dushanbe", categorySlug: "santekhniki" }),
    ).rejects.toThrow();

    failFirst = false;
    const retry = await getSpecialists({ citySlug: "dushanbe", categorySlug: "santekhniki" });
    expect(retry.source).toBe("api");
  });
});

describe("страницы категорий: один запрос мастеров на город", () => {
  const card = (id: string, categoryId: string) => ({ id, services: [{ category_id: categoryId }] });
  const TREE = [
    {
      id: "root",
      parent_id: null,
      slug: "root",
      children: [
        { id: "a", parent_id: "root", slug: "a", children: [] },
        { id: "b", parent_id: "root", slug: "b", children: [] },
      ],
    },
  ];

  function stub(lastPage: number) {
    const fetchMock = vi.fn(async (input: RequestInfo | URL) => {
      const url = String(input);
      if (url.includes("/catalog/categories")) return jsonResponse({ data: TREE });
      if (url.includes("/catalog/cities")) return jsonResponse({ data: [CITY] });
      return jsonResponse({
        data: [card("m-a", "a"), card("m-b", "b"), card("m-root", "root")],
        meta: { last_page: lastPage, total: 3 },
      });
    });
    vi.stubGlobal("fetch", fetchMock);
    return fetchMock;
  }

  it("категории отбираются на месте по правилу бэкенда", async () => {
    const fetchMock = stub(1);
    const { getCategoryPageSpecialists } = await import("@/lib/api");
    const ids = async (slug: string) =>
      (await getCategoryPageSpecialists("dushanbe", slug)).data.map((s) => s.id);

    const [root, a, b] = await Promise.all([ids("root"), ids("a"), ids("b")]);

    expect(root).toEqual(["m-a", "m-b", "m-root"]);
    expect(a).toEqual(["m-a", "m-root"]);
    expect(b).toEqual(["m-b", "m-root"]);
    expect(countByPath(fetchMock, "/specialists")).toBe(1);
  });

  it("если город не поместился в потолок, фильтрует бэкенд", async () => {
    const fetchMock = stub(50);
    const { getCategoryPageSpecialists } = await import("@/lib/api");

    await getCategoryPageSpecialists("dushanbe", "a");

    expect(countByPath(fetchMock, "category_id=a")).toBeGreaterThan(0);
  });
});

describe("sitemap: API недоступен", () => {
  it("отдаёт статику и посадочные, а не падает", async () => {
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new Error("ECONNREFUSED")));

    const { default: sitemap } = await import("@/app/sitemap");
    const entries = await sitemap();

    expect(entries.length).toBeGreaterThan(0);
    expect(entries.some((entry) => entry.url.endsWith("/privacy"))).toBe(true);
  });
});
