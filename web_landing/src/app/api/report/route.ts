import { NextResponse } from "next/server";
import { getApiBaseUrl, getTrustedClientIp, isValidIp, siteServerHeaders } from "@/lib/config";
import { checkRateLimit } from "@/lib/rate-limit";
import { reportFromPayload } from "@/lib/report";

/**
 * POST /api/report — приём жалобы UGC-модерации с лендинга.
 *
 * Гость (без авторизации) жалуется на анкету мастера, заказ или отзыв.
 * Если NEXT_PUBLIC_API_URL задан — проксируем на бэкенд
 * (POST {API}/api/v1/reports). Если не задан — честно отвечаем 503:
 * модерации без бэкенда нет, имитировать успех нельзя.
 *
 * Ограничения: тело ≤ 16 КБ, отправляется только нормализованный payload,
 * IP клиента — из доверенного заголовка платформы (не из клиентского XFF),
 * лимит жалоб на IP + honeypot-ловушка против мусора.
 */
const MAX_BODY_BYTES = 16_384;

// Burst-лимит жалоб (5/10 мин с IP) — общий лимитер lib/rate-limit:
// память инстанса по умолчанию, распределённый счётчик при заданном
// Upstash REST (env). Здесь вызываем ДО разбора тела, как было раньше.

/** Текст ошибки бэкенда показываем только для 422 и только короткий. */
function safeBackendMessage(body: unknown): string {
  const message =
    typeof body === "object" && body !== null
      ? (body as { message?: unknown }).message
      : undefined;
  if (typeof message === "string" && message.length > 0 && message.length <= 200) {
    return message;
  }
  return "Не удалось принять жалобу: проверьте данные.";
}

export async function POST(request: Request) {
  const limit = await checkRateLimit("report", request.headers);
  if (!limit.allowed) {
    const response = NextResponse.json(
      { status: "error", message: "Слишком много жалоб. Попробуйте через несколько минут." },
      { status: 429 },
    );
    response.headers.set("Retry-After", String(limit.retryAfter));
    return response;
  }

  const contentLength = Number(request.headers.get("content-length") ?? "0");
  if (contentLength > MAX_BODY_BYTES) {
    return NextResponse.json(
      { status: "error", message: "Жалоба слишком большая. Сократите комментарий." },
      { status: 413 },
    );
  }

  let payload: unknown;
  try {
    const raw = await request.text();
    if (Buffer.byteLength(raw, "utf8") > MAX_BODY_BYTES) {
      return NextResponse.json(
        { status: "error", message: "Жалоба слишком большая. Сократите комментарий." },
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

  // Honeypot: скрытое поле заполняют только боты. Отвечаем «успехом»,
  // но в бэкенд не идём — жалоба просто не создаётся.
  const trap =
    typeof payload === "object" && payload !== null
      ? (payload as { trap_field?: unknown }).trap_field
      : undefined;
  if (typeof trap === "string" && trap.trim() !== "") {
    return NextResponse.json({ status: "submitted" }, { status: 201 });
  }

  // Валидируем и нормализуем: в бэкенд уходит только проверенный объект.
  const report = reportFromPayload(payload);
  if (!report) {
    return NextResponse.json(
      {
        status: "error",
        message:
          "Проверьте жалобу: что жалоба (анкета/заказ/отзыв), идентификатор объекта и причина.",
      },
      { status: 422 },
    );
  }

  const base = getApiBaseUrl();
  if (!base) {
    return NextResponse.json(
      {
        status: "error",
        message:
          "Жалобы пока не принимаются: сервис модерации ещё не запущен. Попробуйте позже.",
      },
      { status: 503 },
    );
  }

  const clientIp = getTrustedClientIp(request.headers);
  const headers: Record<string, string> = {
    "Content-Type": "application/json",
    Accept: "application/json",
    ...siteServerHeaders(clientIp),
  };
  if (isValidIp(clientIp)) {
    headers["X-Forwarded-For"] = clientIp as string;
  }

  try {
    const response = await fetch(`${base}/api/v1/reports`, {
      method: "POST",
      headers,
      body: JSON.stringify(report),
      signal: AbortSignal.timeout(6000),
    });

    if (response.ok) {
      return NextResponse.json({ status: "submitted" }, { status: 201 });
    }

    if (response.status === 404) {
      // Бэкенд не нашёл объект жалобы (анкета/заказ/отзыв снят или удалён).
      // Это ответ пользователю, а не сбой сервиса.
      return NextResponse.json(
        { status: "error", message: "Объект жалобы не найден: возможно, анкета уже снята." },
        { status: 404 },
      );
    }

    if (response.status === 422) {
      const body = await response.json().catch(() => null);
      return NextResponse.json(
        { status: "error", message: safeBackendMessage(body) },
        { status: 422 },
      );
    }

    if (response.status === 429) {
      const result = NextResponse.json(
        { status: "error", message: "Слишком много жалоб. Попробуйте позже." },
        { status: 429 },
      );
      const retryAfter = response.headers.get("Retry-After");
      if (retryAfter) result.headers.set("Retry-After", retryAfter);
      return result;
    }

    // 5xx и прочие: фиксированный текст — внутренние детали бэкенда наружу
    // не уходят (в APP_DEBUG-сообщении могут быть стектрейс, SQL и пути).
    return NextResponse.json(
      { status: "error", message: "Сервис жалоб временно недоступен. Попробуйте позже." },
      { status: 502 },
    );
  } catch {
    return NextResponse.json(
      { status: "error", message: "Сервис жалоб временно недоступен. Попробуйте позже." },
      { status: 502 },
    );
  }
}
