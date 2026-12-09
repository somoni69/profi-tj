import { NextResponse } from "next/server";
import { submitLead } from "@/lib/api";
import { getTelegramUrl, getTrustedClientIp } from "@/lib/config";
import { masterLeadFromPayload } from "@/lib/validation";

/**
 * POST /api/leads — приём анкеты мастера с лендинга.
 *
 * Если NEXT_PUBLIC_API_URL задан — проксируем на бэкенд (POST {API}/api/v1/leads).
 * Если не задан — честно отвечаем {status: "not_launched"}: ничего не сохраняем
 * и не имитируем успех. UI предлагает написать в Telegram.
 *
 * Ограничения: тело ≤ 4 КБ, отправляется только нормализованный payload,
 * IP клиента — из доверенного заголовка платформы (не из клиентского XFF).
 */
const MAX_BODY_BYTES = 4096;

/** Не больше 5 заявок за 10 минут с одного IP. */
const RATE_LIMIT_MAX = 5;
/** Если IP неизвестен — общий котёл, чтобы анонимный поток тоже упирался в потолок. */
const RATE_LIMIT_MAX_ANON = 20;
const RATE_LIMIT_WINDOW_MS = 10 * 60 * 1000;

type Bucket = { count: number; resetAt: number };

const buckets = new Map<string, Bucket>();

/** Счётчики живут в памяти процесса: без уборки карта растёт при смене IP. */
function purgeExpiredBuckets(now: number): void {
  if (buckets.size < 1000) return;
  for (const [key, bucket] of buckets) {
    if (bucket.resetAt <= now) buckets.delete(key);
  }
}

/** Сброс для тестов: счётчик живёт в памяти модуля. */
export function resetLeadRateLimit(): void {
  buckets.clear();
}

function checkRateLimit(headers: Headers): { allowed: boolean; retryAfter: number } {
  const now = Date.now();
  purgeExpiredBuckets(now);
  const ip = getTrustedClientIp(headers);
  const key = ip ? `ip:${ip}` : "anon";
  const max = ip ? RATE_LIMIT_MAX : RATE_LIMIT_MAX_ANON;
  const bucket = buckets.get(key);

  if (!bucket || bucket.resetAt <= now) {
    buckets.set(key, { count: 1, resetAt: now + RATE_LIMIT_WINDOW_MS });
    return { allowed: true, retryAfter: 0 };
  }

  bucket.count += 1;
  if (bucket.count > max) {
    return { allowed: false, retryAfter: Math.ceil((bucket.resetAt - now) / 1000) };
  }
  return { allowed: true, retryAfter: 0 };
}

export async function POST(request: Request) {
  const contentLength = Number(request.headers.get("content-length") ?? "0");
  if (contentLength > MAX_BODY_BYTES) {
    return NextResponse.json(
      { status: "error", message: "Заявка слишком большая. Попробуйте сократить текст." },
      { status: 413 },
    );
  }

  let payload: unknown;
  try {
    const raw = await request.text();
    if (raw.length > MAX_BODY_BYTES) {
      return NextResponse.json(
        { status: "error", message: "Заявка слишком большая. Попробуйте сократить текст." },
        { status: 413 },
      );
    }
    payload = JSON.parse(raw);
  } catch {
    return NextResponse.json(
      { status: "error", message: "Некорректный JSON" },
      { status: 400 },
    );
  }

  const limit = checkRateLimit(request.headers);
  if (!limit.allowed) {
    const response = NextResponse.json(
      { status: "error", message: "Слишком много заявок. Попробуйте через несколько минут." },
      { status: 429 },
    );
    response.headers.set("Retry-After", String(limit.retryAfter));
    return response;
  }

  // Валидируем и нормализуем: в бэкенд уходит только проверенный объект
  // (нормализованный телефон +992XXXXXXXXX, без лишних полей).
  const lead = masterLeadFromPayload(payload);
  if (!lead) {
    return NextResponse.json(
      { status: "error", message: "Проверьте поля анкеты: имя, телефон +992, город, категория, опыт" },
      { status: 422 },
    );
  }

  // IP клиента — только из заголовка, заданного оператором платформы.
  const clientIp = getTrustedClientIp(request.headers);

  const result = await submitLead(lead, clientIp ?? undefined);

  if (result.status === "not_launched") {
    return NextResponse.json({
      status: "not_launched",
      telegram_url: getTelegramUrl(),
    });
  }
  if (result.status === "error") {
    // 422/429 пробрасываем как есть (не маскируем под 502), Retry-After сохраняем —
    // клиент может отступить. Остальные статусы — фиксированный текст.
    const status =
      result.httpStatus === 422 ? 422 : result.httpStatus === 429 ? 429 : 502;
    const response = NextResponse.json(
      { status: "error", message: result.message ?? "Бэкенд недоступен" },
      { status },
    );
    if (result.retryAfter) response.headers.set("Retry-After", result.retryAfter);
    return response;
  }
  return NextResponse.json({ status: "submitted" }, { status: 201 });
}
