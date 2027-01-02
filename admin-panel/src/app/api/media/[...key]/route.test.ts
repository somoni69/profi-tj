import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { mediaSrc } from "@/lib/media";
import nextConfig from "../../../../../next.config";
import { GET } from "./route";

const { jar } = vi.hoisted(() => ({ jar: new Map<string, string>() }));
vi.mock("next/headers", () => ({
  cookies: async () => ({ get: (name: string) => (jar.has(name) ? { name, value: jar.get(name) } : undefined) }),
}));

const KEY = `portfolio/018f5a10-7c2a-7a11-8b01-000000000001/${"aB3".padEnd(40, "x")}.webp`;
const get = (key: string) => GET(new Request("http://panel.test/api/media/x"), { params: Promise.resolve({ key: key.split("/") }) });
const image = (type = "image/webp", status = 200) => new Response("bytes", { status, headers: { "Content-Type": type } });

function stub(answer: () => Response | Promise<Response>) {
  const mock = vi.fn<(url: string, init?: RequestInit) => Promise<Response>>(async () => answer());
  vi.stubGlobal("fetch", mock);
  return mock;
}

beforeEach(() => {
  vi.stubEnv("API_URL", "http://api.test/");
  jar.set("profi_admin_token", "secret");
});
afterEach(() => {
  jar.clear();
  vi.unstubAllGlobals();
});

describe("GET /api/media", () => {
  it("отдаёт фото и не передаёт токен наружу", async () => {
    const mock = stub(image);
    const response = await get(KEY);
    expect(await response.text()).toBe("bytes");
    expect(response.headers.get("Content-Type")).toBe("image/webp");
    expect(response.headers.get("Cache-Control")).toContain("private");
    expect(mock.mock.calls[0][0]).toBe(`http://api.test/media/${KEY}`);
    expect(JSON.stringify(mock.mock.calls[0][1])).not.toContain("secret");
    expect(mock.mock.calls[0][1]?.headers).toBeUndefined();
  });

  it("без cookie и с чужим путём никуда не ходит", async () => {
    const mock = stub(image);
    for (const key of ["../api/v1/admin/desk", `${KEY}/..`, `${KEY}?x=1`, "portfolio/a/b.webp", KEY.replace(".webp", ".svg")]) {
      expect((await get(key)).status).toBe(404);
    }
    jar.clear();
    const unauthorized = await get(KEY);
    expect(unauthorized.status).toBe(401);
    expect(unauthorized.headers.get("Cache-Control")).toBe("no-store");
    expect(mock).not.toHaveBeenCalled();
  });

  it.each([["нет файла", "application/xml", 404], ["не картинка", "text/html", 200], ["SVG", "image/svg+xml", 200]])(
    "%s: 404",
    async (_name, type, status) => {
      stub(() => image(type, status));
      expect((await get(KEY)).status).toBe(404);
    },
  );

  it("недоступное хранилище — 502", async () => {
    vi.spyOn(console, "error").mockImplementation(() => {});
    stub(() => Promise.reject(new TypeError("network")));
    expect((await get(KEY)).status).toBe(502);
  });
});

describe("источник картинок", () => {
  it("адрес API превращает в свой, чужой отбрасывает", () => {
    expect(mediaSrc(`https://api.test/media/${KEY}`)).toBe(`/api/media/${KEY}`);
    expect(mediaSrc("https://evil.test/pixel.png")).toBeNull();
    expect(mediaSrc("javascript:alert(1)")).toBeNull();
    expect(mediaSrc(null)).toBeNull();
  });

  it("CSP не пускает картинки с других адресов", async () => {
    const [{ headers }] = (await nextConfig.headers?.()) ?? [];
    const csp = headers.find((header) => header.key === "Content-Security-Policy")?.value;
    expect(csp?.split("; ")).toContain("img-src 'self' data:");
  });
});
