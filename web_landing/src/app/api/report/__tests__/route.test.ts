import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { POST } from "@/app/api/report/route";

/**
 * POST /api/report — прокси жалобы гостя на бэкенд (POST {API}/api/v1/reports).
 *
 * Гость без авторизации; ограничения: валидация, лимит запросов, honeypot.
 */
const VALID_REPORT = {
  reportable_type: "user",
  reportable_id: "018f5a10-7c2a-7a11-8b01-000000000001",
  reason: "spam",
  comment: "В анкете реклама стороннего сервиса",
};

/** Уникальный IP на тест: счётчики лимита живут в модуле и не сбрасываются. */
let ipCounter = 0;
function nextIp(): string {
  ipCounter += 1;
  return `203.0.113.${ipCounter}`;
}

function makeRequest(body: unknown, headers: Record<string, string> = {}): Request {
  return new Request("http://localhost/api/report", {
    method: "POST",
    headers: { "Content-Type": "application/json", ...headers },
    body: typeof body === "string" ? body : JSON.stringify(body),
  });
}

beforeEach(() => {
  vi.stubEnv("NEXT_PUBLIC_TRUSTED_IP_HEADER", "x-test-ip");
});

afterEach(() => {
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
});

describe("POST /api/report: прокси на бэкенд", () => {
  it("без NEXT_PUBLIC_API_URL честно отвечает 503 (модерации без бэкенда нет)", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");
    const response = await POST(makeRequest(VALID_REPORT, { "x-test-ip": nextIp() }));
    expect(response.status).toBe(503);
    const body = await response.json();
    expect(body.status).toBe("error");
    expect(body.message).toContain("Жалобы пока не принимаются");
  });

  it("валидная жалоба уходит на POST /api/v1/reports и возвращает 201", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      status: 201,
      json: async () => ({ data: { id: "report-1" } }),
      headers: new Headers(),
    } as unknown as Response);
    vi.stubGlobal("fetch", fetchMock);

    const response = await POST(makeRequest(VALID_REPORT, { "x-test-ip": nextIp() }));

    expect(response.status).toBe(201);
    expect((await response.json()).status).toBe("submitted");
    expect(fetchMock.mock.calls[0][0]).toBe("https://api.example.tj/api/v1/reports");
    expect(fetchMock.mock.calls[0][1].method).toBe("POST");
  });

  it("в бэкенд уходит нормализованная жалоба (без лишних полей)", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      status: 201,
      json: async () => ({ data: { id: "report-1" } }),
      headers: new Headers(),
    } as unknown as Response);
    vi.stubGlobal("fetch", fetchMock);

    await POST(
      makeRequest(
        { ...VALID_REPORT, comment: "  спам  ", extra: "мусор" },
        { "x-test-ip": nextIp() },
      ),
    );

    const [, init] = fetchMock.mock.calls[0];
    const body = JSON.parse(init.body);
    expect(body).toEqual({
      reportable_type: "user",
      reportable_id: VALID_REPORT.reportable_id,
      reason: "spam",
      comment: "спам",
    });
  });

  it("IP форвардится только из доверенного заголовка платформы", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      status: 201,
      json: async () => ({ data: { id: "report-1" } }),
      headers: new Headers(),
    } as unknown as Response);
    vi.stubGlobal("fetch", fetchMock);

    const ip = nextIp();
    await POST(
      makeRequest(VALID_REPORT, {
        "x-test-ip": ip,
        "X-Forwarded-For": "198.51.100.77",
      }),
    );

    const [, init] = fetchMock.mock.calls[0];
    expect(init.headers["X-Forwarded-For"]).toBe(ip);
  });
});

describe("POST /api/report: валидация и защита от мусора", () => {
  it("неизвестный тип объекта → 422, в бэкенд не идём", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);

    const response = await POST(
      makeRequest({ ...VALID_REPORT, reportable_type: "payment" }, { "x-test-ip": nextIp() }),
    );

    expect(response.status).toBe(422);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("неизвестная причина → 422", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);

    const response = await POST(
      makeRequest({ ...VALID_REPORT, reason: "hate" }, { "x-test-ip": nextIp() }),
    );

    expect(response.status).toBe(422);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("id не UUID → 422", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);

    const response = await POST(
      makeRequest({ ...VALID_REPORT, reportable_id: "../../admin/users" }, { "x-test-ip": nextIp() }),
    );

    expect(response.status).toBe(422);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("комментарий длиннее 2000 символов → 422", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);

    const response = await POST(
      makeRequest({ ...VALID_REPORT, comment: "я".repeat(2001) }, { "x-test-ip": nextIp() }),
    );

    expect(response.status).toBe(422);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("битый JSON → 400", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const response = await POST(makeRequest("{не json", { "x-test-ip": nextIp() }));
    expect(response.status).toBe(400);
  });

  it("слишком большое тело → 413, до похода в бэкенд", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);

    // 9000 кириллических символов меньше лимита в UTF-16, но > 16384 байт в UTF-8.
    const response = await POST(
      makeRequest({ ...VALID_REPORT, comment: "я".repeat(9000) }, { "x-test-ip": nextIp() }),
    );

    expect(response.status).toBe(413);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("honeypot заполнен → жалоба не создаётся (201 без похода в бэкенд)", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);

    const response = await POST(
      makeRequest({ ...VALID_REPORT, trap_field: "http://spam.example" }, { "x-test-ip": nextIp() }),
    );

    expect(response.status).toBe(201);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("лимит запросов: после 5 жалоб с одного IP — 429", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: true,
        status: 201,
        json: async () => ({ data: { id: "report-1" } }),
        headers: new Headers(),
      } as unknown as Response),
    );

    const ip = nextIp();
    for (let attempt = 0; attempt < 5; attempt++) {
      const ok = await POST(makeRequest(VALID_REPORT, { "x-test-ip": ip }));
      expect(ok.status).toBe(201);
    }

    const limited = await POST(makeRequest(VALID_REPORT, { "x-test-ip": ip }));
    expect(limited.status).toBe(429);
    expect(limited.headers.get("Retry-After")).toBeTruthy();
    expect((await limited.json()).message).toContain("Слишком много жалоб");
  });
});

describe("POST /api/report: ошибки бэкенда", () => {
  it("422 бэкенда пробрасывается с понятным текстом", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: false,
        status: 422,
        json: async () => ({ message: "Объект жалобы не найден." }),
        headers: new Headers(),
      } as unknown as Response),
    );

    const response = await POST(makeRequest(VALID_REPORT, { "x-test-ip": nextIp() }));
    expect(response.status).toBe(422);
    expect((await response.json()).message).toBe("Объект жалобы не найден.");
  });

  it("404 бэкенда (объект жалобы не найден) — понятный текст, а не «сервис недоступен»", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: false,
        status: 404,
        json: async () => ({ message: "Объект жалобы не найден." }),
        headers: new Headers(),
      } as unknown as Response),
    );

    const response = await POST(makeRequest(VALID_REPORT, { "x-test-ip": nextIp() }));
    expect(response.status).toBe(404);
    const body = await response.json();
    expect(body.status).toBe("error");
    expect(body.message).toContain("не найден");
    expect(body.message).not.toContain("недоступен");
  });

  it("429 бэкенда пробрасывается вместе с Retry-After", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: false,
        status: 429,
        json: async () => ({ message: "Слишком много жалоб." }),
        headers: new Headers({ "Retry-After": "3600" }),
      } as unknown as Response),
    );

    const response = await POST(makeRequest(VALID_REPORT, { "x-test-ip": nextIp() }));
    expect(response.status).toBe(429);
    expect(response.headers.get("Retry-After")).toBe("3600");
  });

  it("5xx бэкенда не раскрывает внутренний текст ошибки", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: false,
        status: 500,
        json: async () => ({ message: "SQLSTATE[42P01]: relation reports does not exist" }),
        headers: new Headers(),
      } as unknown as Response),
    );

    const response = await POST(makeRequest(VALID_REPORT, { "x-test-ip": nextIp() }));
    expect(response.status).toBe(502);
    const body = await response.json();
    expect(body.message).toBe("Сервис жалоб временно недоступен. Попробуйте позже.");
    expect(body.message).not.toContain("SQLSTATE");
  });

  it("недоступный бэкенд → 502, без имитации успеха", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new Error("down")));

    const response = await POST(makeRequest(VALID_REPORT, { "x-test-ip": nextIp() }));
    expect(response.status).toBe(502);
    expect((await response.json()).status).toBe("error");
  });
});
