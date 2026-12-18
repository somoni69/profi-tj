import { existsSync } from "node:fs";
import { join } from "node:path";
import type { Metadata } from "next";
import { afterEach, describe, expect, it, vi } from "vitest";

/**
 * OpenGraph-разметка главной и /master.
 *
 * Next.js shallow-merge заменяет openGraph целиком: если в page-метаданных
 * нет images — картинка пропадает, даже когда она объявлена в layout
 * (аудит W-L1).
 */
afterEach(() => {
  vi.unstubAllEnvs();
});

// Тип берём у Next: в Next 16 openGraph допускает null, поэтому собственный
// литеральный тип больше не подходит (ошибка TS2345 при проверке сборки).
function ogImages(metadata: Metadata | null | undefined): { url: string }[] {
  const images = metadata?.openGraph?.images;
  if (!images) return [];
  return (Array.isArray(images) ? images : [images]) as { url: string }[];
}

describe("og:image на главной", () => {
  it("объявляет абсолютный URL картинки /brand/og_image.png", async () => {
    vi.stubEnv("NEXT_PUBLIC_SITE_URL", "https://profi.tj");
    const { metadata } = await import("@/app/page");

    const images = ogImages(metadata);
    expect(images).toHaveLength(1);
    expect(images[0].url).toBe("https://profi.tj/brand/og_image.png");
    expect(metadata.openGraph?.url).toBe("https://profi.tj/");
  });
});

describe("og:image на /master", () => {
  it("объявляет абсолютный URL картинки /brand/og_image.png", async () => {
    vi.stubEnv("NEXT_PUBLIC_SITE_URL", "https://profi.tj");
    const { metadata } = await import("@/app/master/page");

    const images = ogImages(metadata);
    expect(images).toHaveLength(1);
    expect(images[0].url).toBe("https://profi.tj/brand/og_image.png");
    expect(metadata.openGraph?.url).toBe("https://profi.tj/master");
  });
});

describe("файл OG-картинки", () => {
  it("/brand/og_image.png лежит в public", () => {
    // vitest может запускаться и из корня репозитория, и из пакета.
    const candidates = [
      join(process.cwd(), "public", "brand", "og_image.png"),
      join(process.cwd(), "web_landing", "public", "brand", "og_image.png"),
    ];
    expect(candidates.some((path) => existsSync(path))).toBe(true);
  });
});
