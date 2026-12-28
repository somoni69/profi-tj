import { afterEach, describe, expect, it, vi } from "vitest";
import { POST, resetLeadRateLimit } from "@/app/api/leads/route";

const VALID_LEAD = {
  name: "Далер",
  phone: "+992901234567",
  city_slug: "dushanbe",
  category_slug: "santekhniki",
  experience_years: 5,
};

function makeRequest(body: unknown): Request {
  return new Request("http://localhost/api/leads", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: typeof body === "string" ? body : JSON.stringify(body),
  });
}

afterEach(() => {
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
  resetLeadRateLimit();
});

describe("POST /api/leads", () => {
  it("без NEXT_PUBLIC_API_URL честно отвечает not_launched (200)", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");
    vi.stubEnv("NEXT_PUBLIC_TELEGRAM_URL", "");
    const response = await POST(makeRequest(VALID_LEAD));
    expect(response.status).toBe(200);
    const body = await response.json();
    expect(body.status).toBe("not_launched");
    expect(body.telegram_url).toBeNull();
  });

  it("not_launched содержит telegram_url из env, если задан", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");
    vi.stubEnv("NEXT_PUBLIC_TELEGRAM_URL", "https://t.me/profitj");
    const response = await POST(makeRequest(VALID_LEAD));
    const body = await response.json();
    expect(body.telegram_url).toBe("https://t.me/profitj");
  });

  it("невалидный payload → 422", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");
    const response = await POST(makeRequest({ name: "", phone: "123" }));
    expect(response.status).toBe(422);
    expect((await response.json()).status).toBe("error");
  });

  it("форма без скриптов: опыт приходит строкой, пустой опыт допустим", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi
      .fn()
      .mockImplementation(async () => Response.json({ data: { id: "l1" } }, { status: 201 }));
    vi.stubGlobal("fetch", fetchMock);
    const send = (experience: string) =>
      POST(
        new Request("http://localhost/api/leads", {
          method: "POST",
          body: new URLSearchParams({ ...VALID_LEAD, experience_years: experience, comment: "" }),
        }),
      );

    expect((await send("5")).status).toBe(201);
    expect((await send("")).status).toBe(201);
    const sent = fetchMock.mock.calls.map(([, init]) => JSON.parse(init.body));
    expect(sent[0].experience_years).toBe(5);
    expect(sent[1]).not.toHaveProperty("experience_years");
  });

  it("битый JSON → 400", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");
    const response = await POST(makeRequest("{не json"));
    expect(response.status).toBe(400);
  });

  it("с заданным API проксирует заявку и отвечает 201 submitted", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      status: 201,
      json: async () => ({ data: { id: "lead-1" } }),
    } as unknown as Response);
    vi.stubGlobal("fetch", fetchMock);
    const response = await POST(makeRequest(VALID_LEAD));
    expect(response.status).toBe(201);
    expect((await response.json()).status).toBe("submitted");
    expect(fetchMock.mock.calls[0][0]).toBe("https://api.example.tj/api/v1/leads");
  });

  it("недоступный бэкенд → 502 error, без имитации успеха", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new Error("down")));
    const response = await POST(makeRequest(VALID_LEAD));
    expect(response.status).toBe(502);
    expect((await response.json()).status).toBe("error");
  });

  it("honeypot: отвечает «успехом», но в бэкенд не идёт", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);
    const response = await POST(
      makeRequest({ ...VALID_LEAD, trap_field: "https://spam.example" }),
    );
    expect(response.status).toBe(201);
    expect((await response.json()).status).toBe("submitted");
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("пустой honeypot заявку не блокирует", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      status: 201,
      json: async () => ({ data: { id: "lead-1" } }),
    } as unknown as Response);
    vi.stubGlobal("fetch", fetchMock);
    const response = await POST(makeRequest({ ...VALID_LEAD, trap_field: "" }));
    expect(response.status).toBe(201);
    expect(fetchMock).toHaveBeenCalledTimes(1);
  });

  it("слишком большое тело → 413, до похода в бэкенд", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);
    const response = await POST(
      makeRequest({ ...VALID_LEAD, comment: "я".repeat(5000) }),
    );
    expect(response.status).toBe(413);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("в бэкенд уходит нормализованная заявка (телефон +992, без лишних полей)", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      status: 201,
      json: async () => ({ data: { id: "lead-1" } }),
    } as unknown as Response);
    vi.stubGlobal("fetch", fetchMock);
    await POST(makeRequest({ ...VALID_LEAD, phone: "901234567", extra: "мусор" }));
    const [, init] = fetchMock.mock.calls[0];
    const body = JSON.parse(init.body);
    expect(body.phone).toBe("+992901234567");
    expect(body.extra).toBeUndefined();
  });

  it("клиентский X-Forwarded-For не форвардится в бэкенд", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      status: 201,
      json: async () => ({ data: { id: "lead-1" } }),
    } as unknown as Response);
    vi.stubGlobal("fetch", fetchMock);
    const request = new Request("http://localhost/api/leads", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-Forwarded-For": "198.51.100.77",
      },
      body: JSON.stringify(VALID_LEAD),
    });
    await POST(request);
    const [, init] = fetchMock.mock.calls[0];
    expect(init.headers["X-Forwarded-For"]).toBeUndefined();
  });

  it("IP форвардится только из доверенного заголовка платформы", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubEnv("NEXT_PUBLIC_TRUSTED_IP_HEADER", "x-vercel-forwarded-for");
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      status: 201,
      json: async () => ({ data: { id: "lead-1" } }),
    } as unknown as Response);
    vi.stubGlobal("fetch", fetchMock);
    const request = new Request("http://localhost/api/leads", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-Forwarded-For": "198.51.100.77",
        "X-Vercel-Forwarded-For": "203.0.113.10",
      },
      body: JSON.stringify(VALID_LEAD),
    });
    await POST(request);
    const [, init] = fetchMock.mock.calls[0];
    expect(init.headers["X-Forwarded-For"]).toBe("203.0.113.10");
    // Секрет не задан: заголовков доверия нет.
    expect(init.headers["X-Profi-Site-Key"]).toBeUndefined();
    expect(init.headers["X-Profi-Client-Ip"]).toBeUndefined();
  });

  it("с SITE_API_KEY называет бэкенду IP гостя", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubEnv("NEXT_PUBLIC_TRUSTED_IP_HEADER", "x-vercel-forwarded-for");
    vi.stubEnv("SITE_API_KEY", "test-site-key");
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      status: 201,
      json: async () => ({ data: { id: "lead-1" } }),
    } as unknown as Response);
    vi.stubGlobal("fetch", fetchMock);
    await POST(
      new Request("http://localhost/api/leads", {
        method: "POST",
        headers: { "Content-Type": "application/json", "X-Vercel-Forwarded-For": "203.0.113.44" },
        body: JSON.stringify(VALID_LEAD),
      }),
    );
    const [, init] = fetchMock.mock.calls[0];
    expect(init.headers["X-Profi-Site-Key"]).toBe("test-site-key");
    expect(init.headers["X-Profi-Client-Ip"]).toBe("203.0.113.44");
  });

  it("шестая заявка без IP упирается в общий лимит и не идёт в бэкенд", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      status: 201,
      json: async () => ({ data: { id: "lead-1" } }),
    } as unknown as Response);
    vi.stubGlobal("fetch", fetchMock);

    for (let i = 0; i < 20; i += 1) {
      const response = await POST(makeRequest(VALID_LEAD));
      expect(response.status).toBe(201);
    }

    const blocked = await POST(makeRequest(VALID_LEAD));
    expect(blocked.status).toBe(429);
    expect(blocked.headers.get("Retry-After")).toBeTruthy();
    expect(fetchMock).toHaveBeenCalledTimes(20);
  });

  it("с доверенным IP лимит жёстче и не обходится клиентским X-Forwarded-For", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubEnv("NEXT_PUBLIC_TRUSTED_IP_HEADER", "x-vercel-forwarded-for");
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      status: 201,
      json: async () => ({ data: { id: "lead-1" } }),
    } as unknown as Response);
    vi.stubGlobal("fetch", fetchMock);

    const request = () =>
      new Request("http://localhost/api/leads", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          // Подмена: клиентский заголовок не должен влиять на ключ лимита.
          "X-Forwarded-For": "198.51.100.77",
          "X-Vercel-Forwarded-For": "203.0.113.10",
        },
        body: JSON.stringify(VALID_LEAD),
      });

    for (let i = 0; i < 5; i += 1) {
      expect((await POST(request())).status).toBe(201);
    }

    const blocked = await POST(request());
    expect(blocked.status).toBe(429);
    expect(blocked.headers.get("Retry-After")).toBeTruthy();
    expect(fetchMock).toHaveBeenCalledTimes(5);

    // Другой доверенный IP — свой счётчик, лимит не общий.
    const other = new Request("http://localhost/api/leads", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-Vercel-Forwarded-For": "203.0.113.11",
      },
      body: JSON.stringify(VALID_LEAD),
    });
    expect((await POST(other)).status).toBe(201);
  });
});