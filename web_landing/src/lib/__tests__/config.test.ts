import { afterEach, describe, expect, it, vi } from "vitest";
import {
  getTelegramUrl,
  getTrustedClientIp,
  isAllowedMediaUrl,
  isUuid,
  isValidIp,
  mediaHosts,
} from "@/lib/config";

afterEach(() => {
  vi.unstubAllEnvs();
});

describe("config: проверки входных данных", () => {
  it("isUuid принимает только UUID", () => {
    expect(isUuid("018f5a10-7c2a-7a11-8b01-000000000001")).toBe(true);
    expect(isUuid("no-such-id")).toBe(false);
    expect(isUuid("../../admin/users")).toBe(false);
    expect(isUuid("")).toBe(false);
    expect(isUuid(null)).toBe(false);
  });

  it("isValidIp отсекает мусор и принимает IPv4/IPv6", () => {
    expect(isValidIp("203.0.113.10")).toBe(true);
    expect(isValidIp("2001:db8::1")).toBe(true);
    expect(isValidIp("999.1.1.1")).toBe(false);
    expect(isValidIp("не-ip")).toBe(false);
    expect(isValidIp(undefined)).toBe(false);
  });

  it("getTelegramUrl пропускает только https t.me/telegram.me", () => {
    vi.stubEnv("NEXT_PUBLIC_TELEGRAM_URL", "https://t.me/profitj");
    expect(getTelegramUrl()).toBe("https://t.me/profitj");

    vi.stubEnv("NEXT_PUBLIC_TELEGRAM_URL", "http://t.me/profitj");
    expect(getTelegramUrl()).toBeNull();

    vi.stubEnv("NEXT_PUBLIC_TELEGRAM_URL", "javascript:alert(1)");
    expect(getTelegramUrl()).toBeNull();

    vi.stubEnv("NEXT_PUBLIC_TELEGRAM_URL", "https://evil.example/profitj");
    expect(getTelegramUrl()).toBeNull();
  });

  it("isAllowedMediaUrl разрешает только свои домены", () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.profi.tj");
    vi.stubEnv("NEXT_PUBLIC_MEDIA_URL", "https://media.profi.tj");
    expect(mediaHosts()).toEqual(["api.profi.tj", "media.profi.tj"]);
    expect(isAllowedMediaUrl("https://media.profi.tj/avatars/a.jpg")).toBe(true);
    expect(isAllowedMediaUrl("https://evil.example/a.jpg")).toBe(false);
    expect(isAllowedMediaUrl("http://media.profi.tj/a.jpg")).toBe(false);
    expect(isAllowedMediaUrl(null)).toBe(false);
  });

  it("getTrustedClientIp без заданного заголовка не возвращает IP", () => {
    vi.stubEnv("NEXT_PUBLIC_TRUSTED_IP_HEADER", "");
    const headers = new Headers({ "X-Forwarded-For": "198.51.100.77" });
    expect(getTrustedClientIp(headers)).toBeNull();
  });

  it("getTrustedClientIp берёт IP из доверенного заголовка, а не из клиентского", () => {
    vi.stubEnv("NEXT_PUBLIC_TRUSTED_IP_HEADER", "x-vercel-forwarded-for");
    const headers = new Headers({
      "X-Forwarded-For": "198.51.100.77",
      "X-Vercel-Forwarded-For": "203.0.113.10",
    });
    expect(getTrustedClientIp(headers)).toBe("203.0.113.10");
  });

  it("getTrustedClientIp отсекает мусор и цепочку XFF берёт с конца", () => {
    vi.stubEnv("NEXT_PUBLIC_TRUSTED_IP_HEADER", "x-forwarded-for");
    const chain = new Headers({ "X-Forwarded-For": "198.51.100.77, 203.0.113.10" });
    expect(getTrustedClientIp(chain)).toBe("203.0.113.10");

    const junk = new Headers({ "X-Forwarded-For": "not-an-ip" });
    expect(getTrustedClientIp(junk)).toBeNull();
  });
});
