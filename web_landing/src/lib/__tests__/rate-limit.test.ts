import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

import { checkRateLimit, resetMemoryRateLimit } from "../rate-limit";

/**
 * Общий burst-лимитер лендинга (lib/rate-limit): память процесса по
 * умолчанию, распределённый счётчик Upstash REST — при заданных env.
 * Семантика прежних локальных лимитеров в ручках: 5/10 мин с IP, 20 anon.
 */

function headersWithIp(ip?: string): Headers {
  return new Headers(ip ? { "x-test-ip": ip } : {});
}

type Entry = { value: number; expiresAt: number | null };

/** Мини-фальшивка Upstash REST: set NX PX / incr / expire / pttl над Map. */
function makeFakeUpstash() {
  const store = new Map<string, Entry>();
  const alive = (key: string): Entry | undefined => {
    const entry = store.get(key);
    if (!entry) return undefined;
    if (entry.expiresAt !== null && entry.expiresAt <= Date.now()) {
      store.delete(key);
      return undefined;
    }
    return entry;
  };

  const fetchMock = vi.fn(async (input: unknown) => {
    const url = new URL(String(input));
    const parts = url.pathname
      .split("/")
      .filter(Boolean)
      .map(decodeURIComponent);
    const [op, key] = parts;
    let result: unknown;
    switch (op) {
      case "set": {
        // set/{key}/0/NX/PX/{ms}
        if (alive(key)) {
          result = null;
        } else {
          store.set(key, { value: 0, expiresAt: Date.now() + Number(parts[5]) });
          result = "OK";
        }
        break;
      }
      case "incr": {
        const entry = alive(key) ?? { value: 0, expiresAt: null };
        entry.value += 1;
        store.set(key, entry);
        result = entry.value;
        break;
      }
      case "expire": {
        const entry = alive(key);
        if (!entry) {
          result = 0;
        } else {
          entry.expiresAt = Date.now() + Number(parts[2]) * 1000;
          result = 1;
        }
        break;
      }
      case "pttl": {
        const entry = alive(key);
        result = !entry ? -2 : entry.expiresAt === null ? -1 : entry.expiresAt - Date.now();
        break;
      }
      default:
        throw new Error(`неизвестная команда ${op}`);
    }
    return {
      ok: true,
      status: 200,
      json: async () => ({ result }),
    } as unknown as Response;
  });

  return { fetchMock, store };
}

beforeEach(() => {
  vi.stubEnv("NEXT_PUBLIC_TRUSTED_IP_HEADER", "x-test-ip");
});

afterEach(() => {
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
  resetMemoryRateLimit();
});

describe("память процесса (без env Upstash)", () => {
  it("5 запросов с IP разрешены, шестой — 429 с Retry-After", async () => {
    const headers = headersWithIp("203.0.113.10");
    for (let i = 0; i < 5; i++) {
      expect((await checkRateLimit("leads", headers)).allowed).toBe(true);
    }
    const blocked = await checkRateLimit("leads", headers);
    expect(blocked.allowed).toBe(false);
    expect(blocked.retryAfter).toBeGreaterThan(0);
    expect(blocked.retryAfter).toBeLessThanOrEqual(600);
  });

  it("без IP — общий котёл на 20", async () => {
    const headers = headersWithIp();
    for (let i = 0; i < 20; i++) {
      expect((await checkRateLimit("report", headers)).allowed).toBe(true);
    }
    expect((await checkRateLimit("report", headers)).allowed).toBe(false);
  });

  it("scope ручек независимы: исчерпанный report не трогает leads", async () => {
    const headers = headersWithIp("203.0.113.11");
    for (let i = 0; i < 6; i++) await checkRateLimit("report", headers);
    expect((await checkRateLimit("report", headers)).allowed).toBe(false);
    expect((await checkRateLimit("leads", headers)).allowed).toBe(true);
  });

  it("без env fetch не вызывается вовсе", async () => {
    const fetchSpy = vi.fn();
    vi.stubGlobal("fetch", fetchSpy);
    await checkRateLimit("leads", headersWithIp("203.0.113.12"));
    expect(fetchSpy).not.toHaveBeenCalled();
  });
});

describe("распределённый счётчик (Upstash REST)", () => {
  beforeEach(() => {
    vi.stubEnv("UPSTASH_REDIS_REST_URL", "https://upstash.example");
    vi.stubEnv("UPSTASH_REDIS_REST_TOKEN", "test-token");
  });

  it("лимит считается в хранилище, память инстанса не тронута", async () => {
    const { fetchMock } = makeFakeUpstash();
    vi.stubGlobal("fetch", fetchMock);
    const headers = headersWithIp("203.0.113.20");

    for (let i = 0; i < 5; i++) {
      expect((await checkRateLimit("leads", headers)).allowed).toBe(true);
    }
    const blocked = await checkRateLimit("leads", headers);
    expect(blocked.allowed).toBe(false);
    expect(blocked.retryAfter).toBeGreaterThan(0);
    expect(fetchMock).toHaveBeenCalled();
    // Каждый запрос в хранилище ограничен по времени сигналом абарта.
    const firstInit = (fetchMock.mock.calls as unknown[][])[0]?.[1] as
      | { signal?: { addEventListener?: unknown } }
      | undefined;
    expect(firstInit?.signal).toBeDefined();
    expect(typeof firstInit?.signal?.addEventListener).toBe("function");

    // Тот же IP без env (другой инстанс без Upstash) стартует с чистого листа:
    vi.unstubAllEnvs();
    vi.stubEnv("NEXT_PUBLIC_TRUSTED_IP_HEADER", "x-test-ip");
    expect((await checkRateLimit("leads", headers)).allowed).toBe(true);
  });

  it("окно протухает: после reset снова разрешено", async () => {
    let nowMs = 1_700_000_000_000;
    vi.spyOn(Date, "now").mockImplementation(() => nowMs);
    const { fetchMock } = makeFakeUpstash();
    vi.stubGlobal("fetch", fetchMock);
    const headers = headersWithIp("203.0.113.21");

    for (let i = 0; i < 5; i++) await checkRateLimit("leads", headers);
    expect((await checkRateLimit("leads", headers)).allowed).toBe(false);

    nowMs += 10 * 60 * 1000 + 1;
    expect((await checkRateLimit("leads", headers)).allowed).toBe(true);
  });

  it("не-https URL хранилища не используется: деградация в память", async () => {
    vi.stubEnv("UPSTASH_REDIS_REST_URL", "http://upstash.example");
    const fetchSpy = vi.fn();
    vi.stubGlobal("fetch", fetchSpy);
    const headers = headersWithIp("203.0.113.30");

    expect((await checkRateLimit("leads", headers)).allowed).toBe(true);
    expect(fetchSpy).not.toHaveBeenCalled();
  });

  it("сбой хранилища деградирует в локальную память, не в отказ", async () => {
    vi.spyOn(console, "error").mockImplementation(() => {});
    vi.stubGlobal(
      "fetch",
      vi.fn(async () => {
        throw new Error("network down");
      }),
    );
    const headers = headersWithIp("203.0.113.22");

    for (let i = 0; i < 5; i++) {
      expect((await checkRateLimit("leads", headers)).allowed).toBe(true);
    }
    expect((await checkRateLimit("leads", headers)).allowed).toBe(false);
  });
});
