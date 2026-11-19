import { afterEach, describe, expect, it, vi } from "vitest";
import { POST } from "@/app/api/leads/route";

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
});