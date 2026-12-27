import { afterEach, describe, expect, it, vi } from "vitest";
import sitemap from "@/app/sitemap";

const REAL_ID = "018f5a10-7c2a-7a11-8b01-000000000001";

afterEach(() => {
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
});

describe("sitemap (аудит H4/M24)", () => {
  it("без API не содержит вымышленных demo-анкет и /master", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");

    const urls = (await sitemap()).map((entry) => entry.url);

    expect(urls.some((url) => url.includes("/specialists/"))).toBe(false);
    expect(urls.some((url) => url.endsWith("/master"))).toBe(false);
    expect(urls.some((url) => url.includes("/dushanbe/klining"))).toBe(true);
    expect(urls.filter((url) => /\/khujand$/.test(url))).toHaveLength(1);
    const entries = await sitemap();
    expect(entries.every((entry) => entry.lastModified === undefined)).toBe(true);
  });

  it("с живым API содержит реальные анкеты мастеров и не пропускает не-UUID", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal(
      "fetch",
      vi.fn().mockImplementation((url: string) => {
        if (url.includes("/specialists")) {
          return Promise.resolve({
            ok: true,
            status: 200,
            json: async () => ({
              data: [{ id: REAL_ID }, { id: "not-a-uuid" }],
              meta: {},
            }),
            headers: new Headers(),
          });
        }
        return Promise.resolve({
          ok: false,
          status: 500,
          json: async () => ({}),
          headers: new Headers(),
        });
      }),
    );

    const urls = (await sitemap()).map((entry) => entry.url);

    expect(urls.some((url) => url.includes(`/specialists/${REAL_ID}`))).toBe(true);
    // Идентификатор из БД уходит в URL — не-UUID в sitemap не попадает (аудит W-M5).
    expect(urls.some((url) => url.includes("/specialists/not-a-uuid"))).toBe(false);
  });
});