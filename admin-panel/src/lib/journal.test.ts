import { afterEach, describe, expect, it, vi } from "vitest";
import {
  buildJournalQuery,
  emptyJournalFilters,
  fetchJournal,
  formatActionMeta,
  formatActionTime,
  normalizeActionRow,
  normalizeJournalPayload,
} from "./journal";

const UUID = "018f5a10-7c2a-7a11-8b01-000000000001";

function jsonResponse(body: unknown, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("formatActionMeta: оплаты", () => {
  it("вид оплаты пишет по-русски", () => {
    expect(formatActionMeta({ kind: "responses", amount: "100.00" })).toBe("вид: пакет откликов; сумма: 100.00");
  });
});

describe("buildJournalQuery", () => {
  it("без фильтров просит только первую страницу", () => {
    expect(buildJournalQuery(emptyJournalFilters, 1)).toBe("page=1");
  });

  it("передаёт валидные фильтры как есть", () => {
    const query = buildJournalQuery(
      {
        action: "user.block",
        targetType: "user",
        actorId: UUID,
        from: "2026-12-01",
        to: "2026-12-18",
      },
      3,
    );

    expect(query).toContain("action=user.block");
    expect(query).toContain("target_type=user");
    expect(query).toContain(`actor_id=${UUID}`);
    expect(query).toContain("from=2026-12-01");
    expect(query).toContain("to=2026-12-18");
    expect(query).toContain("page=3");
  });

  it("выкидывает мусорные значения, чтобы они не ушли в бэкенд", () => {
    const query = buildJournalQuery(
      {
        action: "не действие",
        targetType: "user&page=99",
        actorId: "123",
        from: "01.12.2026",
        to: "",
      },
      1,
    );

    expect(query).toBe("page=1");
  });

  it("страницу нормализует в положительное целое", () => {
    expect(buildJournalQuery(emptyJournalFilters, 0)).toBe("page=1");
    expect(buildJournalQuery(emptyJournalFilters, -5)).toBe("page=1");
    expect(buildJournalQuery(emptyJournalFilters, 2.7)).toBe("page=2");
  });
});

describe("normalizeActionRow", () => {
  it("переводит контракт бэкенда в camelCase", () => {
    const row = normalizeActionRow({
      id: "a1",
      actor_id: UUID,
      actor_name: "Далер",
      action: "user.block",
      target_type: "user",
      target_id: "b2",
      meta: { reason: "спам" },
      created_at: "2026-12-18T10:16:00+05:00",
    });

    expect(row).toEqual({
      id: "a1",
      actorId: UUID,
      actorName: "Далер",
      action: "user.block",
      targetType: "user",
      targetId: "b2",
      meta: { reason: "спам" },
      createdAt: "2026-12-18T10:16:00+05:00",
    });
  });

  it("пустой meta остаётся null, а не превращается в «null»", () => {
    const row = normalizeActionRow({ id: "a1", meta: null });

    expect(row?.meta).toBeNull();
    expect(row?.targetId).toBeNull();
    expect(row?.actorName).toBe("");
  });

  it("строка без id не превращается в строку таблицы", () => {
    expect(normalizeActionRow({ actor_name: "Далер" })).toBeNull();
    expect(normalizeActionRow(null)).toBeNull();
  });
});

describe("normalizeJournalPayload", () => {
  it("читает строки и мета-данные пагинации", () => {
    const page = normalizeJournalPayload({
      data: [{ id: "a1", action: "order.cancel", target_type: "order" }],
      links: { first: null, last: "http://panel.test?page=3" },
      meta: { current_page: 2, last_page: 3, per_page: 20, total: 41 },
    });

    expect(page.rows).toHaveLength(1);
    expect(page.currentPage).toBe(2);
    expect(page.lastPage).toBe(3);
    expect(page.perPage).toBe(20);
    expect(page.total).toBe(41);
  });

  it("без мета-данных остаётся на первой странице", () => {
    const page = normalizeJournalPayload({ data: [] });

    expect(page.rows).toEqual([]);
    expect(page.currentPage).toBe(1);
    expect(page.lastPage).toBe(1);
    expect(page.perPage).toBe(20);
  });

  it("мусорный ответ не роняет раздел", () => {
    const page = normalizeJournalPayload({ data: "не массив", meta: "не объект" });

    expect(page.rows).toEqual([]);
    expect(page.currentPage).toBe(1);
  });
});

describe("formatActionTime", () => {
  it("показывает дату и время в том виде, в каком их отдал сервер", () => {
    expect(formatActionTime("2026-12-18T10:16:00+05:00")).toBe("18.12.2026, 10:16");
    expect(formatActionTime("2026-12-18 10:16:00")).toBe("18.12.2026, 10:16");
  });

  it("неразобранное время не теряет исходное значение", () => {
    expect(formatActionTime("вчера")).toBe("вчера");
    expect(formatActionTime("")).toBe("—");
  });
});

describe("formatActionMeta", () => {
  it("пустые значения не показываются как «null»", () => {
    expect(formatActionMeta(null)).toBe("—");
    expect(formatActionMeta({})).toBe("—");
    expect(formatActionMeta({ reason: null, note: undefined })).toBe("—");
    expect(formatActionMeta({ reason: "спам", note: null })).toBe("причина: спам");
  });

  it("собирает детали компактной строкой", () => {
    expect(formatActionMeta({ reason: "спам", active: false, count: 2 })).toBe(
      "причина: спам; активна: нет; count: 2",
    );
  });

  it("переводит известные статусы деталей на русский", () => {
    expect(formatActionMeta({ from: "active", to: "blocked" })).toBe(
      "было: активен; стало: заблокирован",
    );
    expect(formatActionMeta({ status: "resolved" })).toBe("статус: решена");
  });
});

describe("fetchJournal", () => {
  it("возвращает строки при успешном ответе", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn(async () =>
        jsonResponse(
          {
            data: [{ id: "a1", action: "user.block", target_type: "user" }],
            meta: { current_page: 1, last_page: 1, per_page: 20, total: 1 },
          },
          200,
        ),
      ),
    );

    const result = await fetchJournal("page=1");

    expect(result.status).toBe("ok");
    if (result.status === "ok") {
      expect(result.page.rows).toHaveLength(1);
      expect(result.page.perPage).toBe(20);
    }
  });

  it("403 и 401 разводит по разным состояниям", async () => {
    vi.stubGlobal("fetch", vi.fn(async () => jsonResponse({ message: "Нужен админ." }, 403)));
    expect((await fetchJournal("page=1")).status).toBe("forbidden");

    vi.stubGlobal("fetch", vi.fn(async () => jsonResponse({ message: "Нужна авторизация." }, 401)));
    expect((await fetchJournal("page=1")).status).toBe("unauthorized");
  });

  it("ошибку сервера показывает с текстом бэкенда", async () => {
    vi.stubGlobal("fetch", vi.fn(async () => jsonResponse({ message: "Журнал недоступен." }, 500)));

    const result = await fetchJournal("page=1");

    expect(result.status).toBe("error");
    if (result.status === "error") expect(result.message).toBe("Журнал недоступен.");
  });

  it("обрыв сети даёт понятное сообщение, а не пустую таблицу", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn(async () => {
        throw new Error("network down");
      }),
    );

    const result = await fetchJournal("page=1");

    expect(result.status).toBe("error");
    if (result.status === "error") expect(result.message).toContain("Сервер админки недоступен");
  });

  it("запрос уходит на прокси панели с фильтрами и страницей", async () => {
    // Тип аргументов задаём явно: иначе кортеж вызовов mock'а выводится как
    // пустой, и обращение к calls[0][0] не проходит проверку типов.
    const fetchMock = vi.fn<(input: RequestInfo | URL, init?: RequestInit) => Promise<Response>>(
      async () => jsonResponse({ data: [] }, 200),
    );
    vi.stubGlobal("fetch", fetchMock);

    await fetchJournal(buildJournalQuery({ ...emptyJournalFilters, action: "user.block" }, 2));

    const url = String(fetchMock.mock.calls[0]?.[0]);
    expect(url).toContain("/api/journal?");
    expect(url).toContain("action=user.block");
    expect(url).toContain("page=2");
  });
});

describe("buildJournalQuery: недописанная дата", () => {
  it.each(["0002-12-01", "0020-12-01", "0202-12-01"])("год %s не уходит на бэкенд", (from) => {
    expect(buildJournalQuery({ ...emptyJournalFilters, from }, 1)).toBe("page=1");
  });
});
