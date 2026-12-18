import { NextResponse } from "next/server";
import { submitLead } from "@/lib/api";
import { getTelegramUrl, getTrustedClientIp } from "@/lib/config";
import { checkRateLimit, resetMemoryRateLimit } from "@/lib/rate-limit";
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

// Burst-лимит заявок (5/10 мин с IP) — общий лимитер lib/rate-limit:
// память инстанса по умолчанию, распределённый счётчик при заданном
// Upstash REST (env). Вызываем после разбора тела, как было раньше.

/** Сброс для тестов: очищает память лимитера в scope «leads». */
export function resetLeadRateLimit(): void {
  resetMemoryRateLimit("leads");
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

  const limit = await checkRateLimit("leads", request.headers);
  if (!limit.allowed) {
    const response = NextResponse.json(
      { status: "error", message: "Слишком много заявок. Попробуйте через несколько минут." },
      { status: 429 },
    );
    response.headers.set("Retry-After", String(limit.retryAfter));
    return response;
  }

  // Honeypot: скрытое поле заполняют только боты. Отвечаем «успехом»,
  // но в бэкенд не идём — заявка просто не создаётся. Лимит запросов при
  // этом уже израсходован: бот упрётся в него, а не в обход.
  const trap =
    typeof payload === "object" && payload !== null
      ? (payload as { trap_field?: unknown }).trap_field
      : undefined;
  if (typeof trap === "string" && trap.trim() !== "") {
    return NextResponse.json({ status: "submitted" }, { status: 201 });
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
