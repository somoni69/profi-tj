import { afterEach, describe, expect, it, vi } from "vitest";
import { GET } from "./route";

const { jar } = vi.hoisted(() => ({ jar: new Map<string, string>() }));

vi.mock("next/headers", () => ({
  cookies: async () => ({
    get: (name: string) => (jar.has(name) ? { name, value: jar.get(name) } : undefined),
  }),
}));

afterEach(() => {
  jar.clear();
  vi.unstubAllGlobals();
  delete process.env.API_URL;
});

describe("GET /api/journal", () => {
  it("без cookie не ходит в Laravel и ставит no-store", async () => {
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);

    const response = await GET(new Request("http://panel.test/api/journal?page=2"));

    expect(response.status).toBe(401);
    expect(response.headers.get("Cache-Control")).toBe("no-store");
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("с cookie проксирует только валидные фильтры", async () => {
    process.env.API_URL = "http://api.test";
    jar.set("profi_admin_token", "t");
    const fetchMock = vi.fn<(input: RequestInfo | URL, init?: RequestInit) => Promise<Response>>(
      async () => Response.json({ data: [] }),
    );
    vi.stubGlobal("fetch", fetchMock);

    const response = await GET(new Request("http://panel.test/api/journal?action=user.block&page=2&evil=1"));

    expect(response.status).toBe(200);
    expect(String(fetchMock.mock.calls[0]?.[0])).toBe("http://api.test/api/v1/admin/actions?action=user.block&page=2");
    expect(response.headers.get("Cache-Control")).toBe("no-store");
  });
});
