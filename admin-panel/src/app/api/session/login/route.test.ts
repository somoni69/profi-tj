import { afterEach, describe, expect, it, vi } from "vitest";
import { POST } from "./route";

const { jar, cookieOptions } = vi.hoisted(() => ({
  jar: new Map<string, string>(),
  cookieOptions: [] as Array<Record<string, unknown>>,
}));

vi.mock("next/headers", () => ({
  cookies: async () => ({
    get: (name: string) => (jar.has(name) ? { name, value: jar.get(name) } : undefined),
    set: (name: string, value: string, options: Record<string, unknown>) => {
      jar.set(name, value);
      cookieOptions.push(options);
    },
    delete: (name: string) => {
      jar.delete(name);
    },
  }),
}));

afterEach(() => {
  jar.clear();
  cookieOptions.length = 0;
  vi.unstubAllGlobals();
  delete process.env.API_URL;
});

describe("POST /api/session/login", () => {
  it("keeps the Sanctum token in an httpOnly cookie and out of the JSON", async () => {
    process.env.API_URL = "http://api.test";
    const fetchMock = vi.fn().mockResolvedValue(
      new Response(
        JSON.stringify({
          data: { token: "secret-token", name: "Админ", phone: "+992900000001", role: "admin" },
        }),
        { status: 200, headers: { "Content-Type": "application/json" } },
      ),
    );
    vi.stubGlobal("fetch", fetchMock);

    const response = await POST(
      new Request("http://panel.test/api/session/login", {
        method: "POST",
        body: JSON.stringify({ login: "operator", password: "test-password" }),
      }),
    );
    const body = await response.json();

    expect(response.status).toBe(200);
    expect(body.data.role).toBe("admin");
    expect(body.data.token).toBeUndefined();
    expect(JSON.stringify(body)).not.toContain("secret-token");
    expect(jar.get("profi_admin_token")).toBe("secret-token");
    expect(cookieOptions[0]).toMatchObject({ httpOnly: true, sameSite: "lax", path: "/" });
    expect(fetchMock).toHaveBeenCalledWith(
      "http://api.test/api/v1/admin/login",
      expect.objectContaining({ method: "POST" }),
    );
  });

  it("says the API is not configured instead of inventing a session", async () => {
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);

    const response = await POST(
      new Request("http://panel.test/api/session/login", {
        method: "POST",
        body: JSON.stringify({ login: "operator", password: "test-password" }),
      }),
    );

    expect(response.status).toBe(503);
    expect(jar.has("profi_admin_token")).toBe(false);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("returns 502 instead of crashing when the backend returns non-JSON 200", async () => {
    process.env.API_URL = "http://api.test";
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue(new Response("<html>bad gateway</html>", { status: 200 })),
    );

    const response = await POST(
      new Request("http://panel.test/api/session/login", {
        method: "POST",
        body: JSON.stringify({ login: "operator", password: "test-password" }),
      }),
    );

    expect(response.status).toBe(502);
    expect(jar.has("profi_admin_token")).toBe(false);
  });
});
