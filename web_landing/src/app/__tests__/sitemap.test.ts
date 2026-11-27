import { afterEach, describe, expect, it, vi } from "vitest";
import sitemap from "@/app/sitemap";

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
  });

  it("с живым API содержит реальные анкеты мастеров", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
    vi.stubGlobal(
      "fetch",
      vi.fn().mockImplementation((url: string) => {
        if (url.includes("/specialists")) {
          return Promise.resolve({
            ok: true,
            status: 200,
            json: async () => ({ data: [{ id: "real-uuid-1" }], meta: {} }),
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

    expect(urls.some((url) => url.includes("/specialists/real-uuid-1"))).toBe(true);
  });
});