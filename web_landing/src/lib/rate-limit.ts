/**
 * Общий burst-лимитер публичных ручек лендинга (/api/leads, /api/report):
 * 5 запросов за 10 минут с известного IP, 20 — с неизвестного («anon»).
 *
 * Хранилище счётчиков:
 * - по умолчанию память процесса — семантика прежних локальных лимитеров
 *   в ручках (на нескольких serverless-инстансах счётчики свои);
 * - если заданы UPSTASH_REDIS_REST_URL и UPSTASH_REDIS_REST_TOKEN —
 *   распределённый счётчик Upstash Redis по REST API (без SDK-зависимости):
 *   лимит становится глобальным на все инстансы. Токен — серверный секрет,
 *   NEXT_PUBLIC_ ему запрещён.
 *
 * Сбой распределённого хранилища не должен класть приём заявок/жалоб:
 * запрос деградирует в локальную память этого инстанса (и ошибка пишется
 * в лог). Счётчики на время сбоя «разъезжаются» между хранилищами —
 * это осознанная деградация вместо недоступности.
 *
 * Общий ограничитель поверх этого — бэкенд: у POST /reports есть
 * throttle по IP/пользователю/объекту (сутки), у POST /leads —
 * дневные лимиты контроллера (5/день по IP, 3/день по телефону).
 * Лендинговый burst-лимитер (окно 10 минут) здесь — более мелкая
 * первая линия перед этими дневными потолками.
 */

import { getTrustedClientIp } from "./config";

export type RateLimitDecision = { allowed: boolean; retryAfter: number };

const MAX_KNOWN_IP = 5;
const MAX_ANON = 20;
const WINDOW_MS = 10 * 60 * 1000;

type IncrementResult = { count: number; resetInMs: number };

/** Счётчики в памяти процесса, ключ включает scope ручки. */
const memoryBuckets = new Map<string, { count: number; resetAt: number }>();

function purgeExpiredBuckets(now: number): void {
  if (memoryBuckets.size < 256) return;
  for (const [key, bucket] of memoryBuckets) {
    if (bucket.resetAt <= now) memoryBuckets.delete(key);
  }
}

function memoryIncrement(key: string, now: number): IncrementResult {
  purgeExpiredBuckets(now);
  const bucket = memoryBuckets.get(key);
  if (!bucket || bucket.resetAt <= now) {
    memoryBuckets.set(key, { count: 1, resetAt: now + WINDOW_MS });
    return { count: 1, resetInMs: WINDOW_MS };
  }
  bucket.count += 1;
  return { count: bucket.count, resetInMs: bucket.resetAt - now };
}

/** Сброс только памяти (тесты); без scope — все счётчики. */
export function resetMemoryRateLimit(scope?: string): void {
  if (!scope) {
    memoryBuckets.clear();
    return;
  }
  const prefix = `${scope}:`;
  for (const key of [...memoryBuckets.keys()]) {
    if (key.startsWith(prefix)) memoryBuckets.delete(key);
  }
}

type UpstashConfig = { url: string; token: string };

function upstashConfig(): UpstashConfig | null {
  const rawUrl = process.env.UPSTASH_REDIS_REST_URL?.trim().replace(/\/+$/, "");
  const token = process.env.UPSTASH_REDIS_REST_TOKEN?.trim();
  if (!rawUrl || !token) return null;
  // Токен едет в Authorization: по http его уведут в открытую сеть.
  // http терпим только для локального прокси при разработке.
  let parsed: URL;
  try {
    parsed = new URL(rawUrl);
  } catch {
    return null;
  }
  const local = parsed.hostname === "localhost" || parsed.hostname === "127.0.0.1";
  if (parsed.protocol !== "https:" && !local) return null;
  return { url: rawUrl, token };
}

async function redisCommand(cfg: UpstashConfig, path: string): Promise<unknown> {
  // Таймаут обязателен: висящий апстрим не должен держать ручку заявки/
  // жалобы — Abort бьёт fetch, и вызывающий уходит в локальную память.
  const response = await fetch(`${cfg.url}/${path}`, {
    headers: { Authorization: `Bearer ${cfg.token}` },
    cache: "no-store",
    signal: AbortSignal.timeout(2_000),
  });
  if (!response.ok) {
    throw new Error(`Upstash вернул ${response.status}`);
  }
  const body = (await response.json()) as { result?: unknown };
  return body.result;
}

async function redisNumber(cfg: UpstashConfig, path: string): Promise<number> {
  const result = await redisCommand(cfg, path);
  if (typeof result !== "number") {
    throw new Error("Upstash: неожиданный результат команды");
  }
  return result;
}

/**
 * Фиксированное окно в Redis: SET NX PX якорит окно (пишет ровно один
 * конкурент), INCR считает. Если INCR создал ключ без TTL (якорь успел
 * протухнуть между командами) — count===1 лечит EXPIRE.
 */
async function upstashIncrement(
  cfg: UpstashConfig,
  key: string,
  windowMs: number,
): Promise<IncrementResult> {
  const enc = encodeURIComponent(key);
  await redisCommand(cfg, `set/${enc}/0/NX/PX/${windowMs}`);
  const count = await redisNumber(cfg, `incr/${enc}`);
  if (count === 1) {
    await redisNumber(cfg, `expire/${enc}/${Math.ceil(windowMs / 1000)}`);
  }
  const ttl = await redisNumber(cfg, `pttl/${enc}`);
  return { count, resetInMs: ttl > 0 ? ttl : windowMs };
}

/**
 * Проверить и инкрементнуть счётчик [scope] для IP из доверенного заголовка.
 * scope разделяет котлы ручек: у каждой раньше была своя Map.
 */
export async function checkRateLimit(
  scope: string,
  headers: Headers,
): Promise<RateLimitDecision> {
  const ip = getTrustedClientIp(headers);
  const key = `${scope}:${ip ? `ip:${ip}` : "anon"}`;
  const max = ip ? MAX_KNOWN_IP : MAX_ANON;

  let result: IncrementResult;
  const cfg = upstashConfig();
  if (cfg) {
    try {
      result = await upstashIncrement(cfg, key, WINDOW_MS);
    } catch (error) {
      console.error("rate-limit: Upstash недоступен, счётчик в памяти инстанса", error);
      result = memoryIncrement(key, Date.now());
    }
  } else {
    result = memoryIncrement(key, Date.now());
  }

  if (result.count > max) {
    return {
      allowed: false,
      retryAfter: Math.max(1, Math.ceil(result.resetInMs / 1000)),
    };
  }
  return { allowed: true, retryAfter: 0 };
}
