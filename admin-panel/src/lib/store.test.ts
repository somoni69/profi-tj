import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import {
  adminActions,
  getAdminData,
  loadDesk,
  refreshStaleDesk,
  resetDesk,
  useAdminNotice,
  useAdminPending,
  useAdminStatus,
  useDeskFreshness,
} from "./store";
import { renderHook } from "@testing-library/react";

const EMPTY_DESK = {
  users: [],
  categories: [],
  orders: [],
  verifications: [],
  reports: [],
  leads: [],
  masters: [],
};

function deskPayload(role: "admin" | "moderator" = "admin") {
  return {
    data: {
      role,
      stats: { ordersToday: 3, openReports: 1 },
      ...EMPTY_DESK,
      users: [{ id: "u1", name: "Далер", phone: "+992900000001", city: "Душанбе", role: "client", status: "active", verified: false, panel: false, isAdmin: false }],
      orders: [{ id: "o1", title: "Ремонт", clientName: "Клиент", city: "Душанбе", category: "Сантехника", budget: null, status: "published" }],
    },
  };
}

function jsonResponse(body: unknown, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

const locationStub = { href: "", replace: vi.fn() };

beforeEach(() => {
  locationStub.href = "";
  locationStub.replace.mockClear();
  Object.defineProperty(window, "location", { value: locationStub, writable: true });
});

afterEach(() => {
  vi.unstubAllGlobals();
  resetDesk();
});

describe("loadDesk", () => {
  it("переводит статус в ready и наполняет строки", async () => {
    vi.stubGlobal("fetch", vi.fn(async () => jsonResponse(deskPayload(), 200)));

    const { result } = renderHook(() => ({ status: useAdminStatus(), notice: useAdminNotice() }));
    expect(result.current.status).toBe("loading");

    await loadDesk();

    expect(result.current.status).toBe("ready");
    expect(result.current.notice).toBeNull();
    expect(getAdminData().users).toHaveLength(1);
  });

  it("на 401 уводит на /login и не ставит ошибку", async () => {
    vi.stubGlobal("fetch", vi.fn(async () => jsonResponse({ message: "Нужна авторизация." }, 401)));

    const { result } = renderHook(() => ({ status: useAdminStatus(), notice: useAdminNotice() }));
    await loadDesk();

    // 401 — сессия мертва: уводим на /login без записи в историю
    // (location.replace вместо href, чтобы «назад» не вернул на сломанный стол).
    expect(locationStub.replace).toHaveBeenCalledWith("/login");
    expect(result.current.notice).toBeNull();
  });

  it("на не-OK ответе ставит статус error и сообщение об ошибке", async () => {
    vi.stubGlobal("fetch", vi.fn(async () => jsonResponse({ message: "boom" }, 500)));

    const { result } = renderHook(() => ({ status: useAdminStatus(), notice: useAdminNotice() }));
    await loadDesk();

    expect(result.current.status).toBe("error");
    expect(result.current.notice).toEqual({ text: "Не удалось загрузить данные.", tone: "error" });
  });

  it("при обрыве сети ставит статус error, а не молчит", async () => {
    vi.stubGlobal("fetch", vi.fn(async () => {
      throw new Error("network down");
    }));

    const { result } = renderHook(() => ({ status: useAdminStatus(), notice: useAdminNotice() }));
    await loadDesk();

    expect(result.current.status).toBe("error");
    expect(result.current.notice?.tone).toBe("error");
  });

  it("повторная загрузка не сбрасывает уже показанные строки", async () => {
    const fetchMock = vi.fn(async () => jsonResponse(deskPayload(), 200));
    vi.stubGlobal("fetch", fetchMock);

    await loadDesk();
    expect(getAdminData().users).toHaveLength(1);

    const { result } = renderHook(() => useAdminStatus());
    const pendingLoad = loadDesk();
    // Строки на месте, пока идёт перезагрузка — таблица не мигает пустой.
    expect(getAdminData().users).toHaveLength(1);
    await pendingLoad;
    expect(result.current).toBe("ready");
  });
});

describe("loadDesk: порядок ответов", () => {
  it("старый ответ, пришедший позже нового, не перетирает строки", async () => {
    const resolvers: Array<(value: Response) => void> = [];
    vi.stubGlobal("fetch", vi.fn(() => new Promise<Response>((resolve) => resolvers.push(resolve))));
    const fresh = deskPayload();
    fresh.data.users = [];

    const first = loadDesk();
    const second = loadDesk();
    resolvers[1](jsonResponse(fresh, 200));
    await second;
    resolvers[0](jsonResponse(deskPayload(), 200));
    await first;

    expect(getAdminData().users).toHaveLength(0);
  });

  it("ответ, пришедший после выхода, не возвращает строки", async () => {
    const pendingGet: { resolve?: (value: Response) => void } = {};
    vi.stubGlobal("fetch", vi.fn(() => new Promise<Response>((resolve) => {
      pendingGet.resolve = resolve;
    })));

    const load = loadDesk();
    resetDesk();
    pendingGet.resolve?.(jsonResponse(deskPayload(), 200));
    await load;

    expect(getAdminData().users).toHaveLength(0);
  });
});

describe("mutate", () => {
  it("успех: сообщение success и перезагрузка строк", async () => {
    const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
      const method = init?.method ?? "GET";
      if (method === "GET") return jsonResponse(deskPayload(), 200);
      return jsonResponse({ data: { ok: true } }, 200);
    });
    vi.stubGlobal("fetch", fetchMock);

    await loadDesk();
    const { result } = renderHook(() => useAdminNotice());

    await vi.waitFor(() => adminActions.block("u1", "Далер"));
    await vi.waitFor(() => expect(result.current?.tone).toBe("success"));

    expect(result.current?.text).toContain("Далер");
    expect(fetchMock.mock.calls.some(([, init]) => (init as RequestInit | undefined)?.method === "POST")).toBe(true);
  });

  it("ошибка сервера: сообщение об ошибке с текстом бэкенда", async () => {
    const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
      const method = init?.method ?? "GET";
      if (method === "GET") return jsonResponse(deskPayload(), 200);
      return jsonResponse({ message: "Пользователь уже не активен." }, 422);
    });
    vi.stubGlobal("fetch", fetchMock);

    await loadDesk();
    const { result } = renderHook(() => useAdminNotice());

    await vi.waitFor(() => adminActions.block("u1", "Далер"));
    await vi.waitFor(() => expect(result.current?.tone).toBe("error"));

    expect(result.current?.text).toBe("Пользователь уже не активен.");
  });

  it("обрыв сети при сохранении не остаётся без ответа", async () => {
    const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
      const method = init?.method ?? "GET";
      if (method === "GET") return jsonResponse(deskPayload(), 200);
      throw new Error("network down");
    });
    vi.stubGlobal("fetch", fetchMock);

    await loadDesk();
    const { result } = renderHook(() => useAdminNotice());

    await vi.waitFor(() => adminActions.block("u1", "Далер"));
    await vi.waitFor(() => expect(result.current?.tone).toBe("error"));

    expect(result.current?.text).toContain("не сохранено");
  });

  it("повторный клик по тому же действию не шлёт второй запрос", async () => {
    // Резолвер POST-запроса держим в объекте: TypeScript сужает тип let-переменной
    // до never, когда присваивание происходит внутри колбэка, и вызов
    // resolvePost?.(...) не проходит проверку типов.
    const pendingPost: { resolve?: (value: Response) => void } = {};
    const fetchMock = vi.fn((input: RequestInfo | URL, init?: RequestInit) => {
      const method = init?.method ?? "GET";
      if (method === "GET") return Promise.resolve(jsonResponse(deskPayload(), 200));
      return new Promise<Response>((resolve) => {
        pendingPost.resolve = resolve;
      });
    });
    vi.stubGlobal("fetch", fetchMock);

    await loadDesk();
    const { result } = renderHook(() => useAdminPending());

    adminActions.block("u1", "Далер");
    await vi.waitFor(() => expect(result.current.has("users:u1")).toBe(true));

    adminActions.block("u1", "Далер");
    adminActions.block("u1", "Далер");

    const postCalls = fetchMock.mock.calls.filter(([, init]) => (init as RequestInit | undefined)?.method === "POST");
    expect(postCalls).toHaveLength(1);

    pendingPost.resolve?.(jsonResponse({ data: { ok: true } }, 200));
    await vi.waitFor(() => expect(result.current.has("users:u1")).toBe(false));
  });

  it("rejectKyc и declineMaster с пустой причиной не уходят на сервер", async () => {
    const fetchMock = vi.fn(async () => jsonResponse(deskPayload(), 200));
    vi.stubGlobal("fetch", fetchMock);

    await loadDesk();
    const before = fetchMock.mock.calls.length;
    adminActions.rejectKyc("v1", "   ");
    adminActions.declineMaster("m1", "   ");
    await Promise.resolve();

    expect(fetchMock.mock.calls.length).toBe(before);
  });
});

describe("после действия", () => {
  /** Стол отвечает `desk`, действия — `action`. */
  function stub(desk: () => Response, action: () => Response) {
    const mock = vi.fn(async (_url: RequestInfo | URL, init?: RequestInit) => ((init?.method ?? "GET") === "GET" ? desk() : action()));
    vi.stubGlobal("fetch", mock);
    return mock;
  }
  const settled = () => renderHook(() => ({
    notice: useAdminNotice(), status: useAdminStatus(), pending: useAdminPending(), freshness: useDeskFreshness(),
  })).result;

  it("отказ бэкенда обновляет строку, которую уже обработал другой оператор", async () => {
    const payload = deskPayload();
    stub(() => jsonResponse(payload, 200), () => {
      payload.data.users[0].status = "blocked";
      return jsonResponse({ message: "Пользователь уже не активен." }, 422);
    });
    await loadDesk();
    const result = settled();

    adminActions.block("u1", "Далер");

    await vi.waitFor(() => expect(getAdminData().users[0].status).toBe("blocked"));
    expect(result.current.notice?.text).toBe("Пользователь уже не активен.");
  });

  it.each([
    [500, "проверьте строку"],
    [502, "проверьте строку"],
    [429, "через минуту"],
  ])("ответ %i объясняет по-русски, что делать", async (code, text) => {
    stub(() => jsonResponse(deskPayload(), 200), () => jsonResponse({ message: "Server Error" }, code));
    await loadDesk();
    const result = settled();

    adminActions.cancelOrder("o1", "Ремонт");

    await vi.waitFor(() => expect(result.current.notice?.tone).toBe("error"));
    expect(result.current.notice?.text).toContain(text);
    expect(result.current.notice?.text).not.toContain("Server Error");
  });

  it("если список не обновился, успех действия и строки остаются на экране", async () => {
    let deskCode = 200;
    stub(() => jsonResponse(deskPayload(), deskCode), () => jsonResponse({ data: { ok: true } }, 200));
    await loadDesk();
    deskCode = 500;
    const result = settled();

    adminActions.cancelOrder("o1", "Ремонт");

    await vi.waitFor(() => expect(result.current.freshness.failed).toBe(true));
    expect(result.current.notice).toEqual({ text: "«Ремонт» отменён.", tone: "success" });
    expect(result.current.status).toBe("ready");
    expect(getAdminData().orders).toHaveLength(1);
  });

  it("снятый доступ убирает строки с экрана", async () => {
    let deskCode = 200;
    stub(() => jsonResponse(deskPayload(), deskCode), () => jsonResponse({}, 200));
    await loadDesk();
    deskCode = 403;

    await loadDesk();

    expect(getAdminData().users).toHaveLength(0);
    expect(settled().current.status).toBe("error");
  });

  it("удачный повтор снимает баннер о сбое загрузки", async () => {
    let deskCode = 500;
    stub(() => jsonResponse(deskPayload(), deskCode), () => jsonResponse({}, 200));
    await loadDesk();
    const result = settled();
    expect(result.current.notice?.tone).toBe("error");
    deskCode = 200;

    await loadDesk();

    await vi.waitFor(() => expect(result.current.notice).toBeNull());
  });
});

describe("refreshStaleDesk", () => {
  afterEach(() => vi.useRealTimers());

  it("перезапрашивает строки старше минуты и не трогает свежие", async () => {
    vi.useFakeTimers({ toFake: ["Date"] });
    const fetchMock = vi.fn(async () => jsonResponse(deskPayload(), 200));
    vi.stubGlobal("fetch", fetchMock);
    await loadDesk();

    refreshStaleDesk();
    expect(fetchMock).toHaveBeenCalledTimes(1);

    vi.setSystemTime(Date.now() + 61_000);
    refreshStaleDesk();
    expect(fetchMock).toHaveBeenCalledTimes(2);
    await loadDesk();
  });
});
