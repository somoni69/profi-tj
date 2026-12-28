import { afterEach, describe, expect, it, vi } from "vitest";
import { GET, POST } from "./route";

const { jar } = vi.hoisted(() => ({ jar: new Map<string, string>() }));

vi.mock("next/headers", () => ({
  cookies: async () => ({
    get: (name: string) => (jar.has(name) ? { name, value: jar.get(name) } : undefined),
    set: () => undefined,
    delete: (name: string) => {
      jar.delete(name);
    },
  }),
}));

afterEach(() => {
  jar.clear();
  vi.unstubAllGlobals();
  delete process.env.API_URL;
});

describe("POST /api/desk", () => {
  it("does not proxy login and does not return a token", async () => {
    process.env.API_URL = "http://api.test";
    const fetchMock = vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ data: { token: "secret-token" } }), {
        status: 200,
        headers: { "Content-Type": "application/json" },
      }),
    );
    vi.stubGlobal("fetch", fetchMock);

    const response = await POST(new Request("http://panel.test/api/desk/verify", { method: "POST", body: "{}" }), {
      params: Promise.resolve({ path: ["verify"] }),
    });
    const body = await response.json();

    expect(response.status).toBe(404);
    expect(JSON.stringify(body)).not.toContain("secret-token");
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("requires the panel cookie before a real action", async () => {
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);

    const response = await POST(
      new Request("http://panel.test/api/desk/users/018f5a10-7c2a-7a11-8b01-000000000001/block", {
        method: "POST",
      }),
      { params: Promise.resolve({ path: ["users", "018f5a10-7c2a-7a11-8b01-000000000001", "block"] }) },
    );

    expect(response.status).toBe(401);
    expect(fetchMock).not.toHaveBeenCalled();
  });
});

describe("GET /api/desk", () => {
  const get = (path: string[], query = "") =>
    GET(new Request(`http://panel.test/api/desk/${path.join("/")}${query}`), { params: Promise.resolve({ path }) });

  it("пропускает только поиск, а фото паспорта больше нет", async () => {
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);
    jar.set("profi_admin_token", "t");

    for (const path of [["wallets"], ["users", "1"], ["verifications", "018f5a10-7c2a-7a11-8b01-000000000001", "photos"], ["actions"]]) {
      expect((await get(path)).status).toBe(404);
    }
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("без cookie не ходит в Laravel", async () => {
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);

    expect((await get(["users"], "?q=a")).status).toBe(401);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("передаёт запрос и страницу, лишнее отбрасывает", async () => {
    process.env.API_URL = "http://api.test";
    jar.set("profi_admin_token", "t");
    const fetchMock = vi.fn(async (url: string) => Response.json({ data: [], url }));
    vi.stubGlobal("fetch", fetchMock);

    const response = await get(["orders"], "?q=%20a%26b%20&page=2&role=admin");

    expect(fetchMock.mock.calls[0][0]).toBe("http://api.test/api/v1/admin/orders?q=a%26b&page=2");
    expect(response.headers.get("Cache-Control")).toBe("no-store");
  });
});
