import { afterEach, describe, expect, it, vi } from "vitest";
import { POST } from "./route";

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
