import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { GET } from "./route";

const { jar } = vi.hoisted(() => ({ jar: new Map<string, string>() }));
vi.mock("next/headers", () => ({
  cookies: async () => ({ get: (name: string) => (jar.has(name) ? { name, value: jar.get(name) } : undefined) }),
}));

function stub(me: Response, plans: Response) {
  const mock = vi.fn(async (url: string) => (url.endsWith("/admin/me") ? me : plans));
  vi.stubGlobal("fetch", mock);
  return mock;
}
const session = (role: string) => Response.json({ data: { role } });
const plans = (value: unknown) => Response.json({ data: { payments_enabled: value } });

beforeEach(() => {
  vi.stubEnv("API_URL", "http://api.test");
  jar.set("profi_admin_token", "t");
});
afterEach(() => {
  jar.clear();
  vi.unstubAllGlobals();
});

describe("GET /api/payments", () => {
  it("без cookie не ходит в Laravel", async () => {
    jar.clear();
    const mock = stub(session("admin"), plans(false));
    expect((await GET()).status).toBe(401);
    expect(mock).not.toHaveBeenCalled();
  });

  it("модератору отказывает и тарифы не запрашивает", async () => {
    const mock = stub(session("moderator"), plans(false));
    expect((await GET()).status).toBe(403);
    expect(mock).toHaveBeenCalledTimes(1);
  });

  it("истёкшую сессию возвращает как есть", async () => {
    stub(Response.json({ message: "x" }, { status: 401 }), plans(false));
    expect((await GET()).status).toBe(401);
  });

  it.each([true, false])("администратору отдаёт только признак: %s", async (enabled) => {
    const mock = stub(session("admin"), plans(enabled));
    const response = await GET();
    expect(await response.json()).toEqual({ data: { paymentsEnabled: enabled } });
    expect(mock.mock.calls[1][0]).toBe("http://api.test/api/v1/plans");
  });

  it.each([
    ["нет ключа", () => Response.json({ data: {} })],
    ["сбой", () => Response.json({}, { status: 500 })],
    ["не JSON", () => new Response("<html>")],
  ])("%s: 502, а не «выключено»", async (_name, answer) => {
    stub(session("admin"), answer());
    expect((await GET()).status).toBe(502);
  });
});
