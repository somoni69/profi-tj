/**
 * Общий приём публичных форм сайта (/api/leads, /api/requests): предел тела,
 * лимит, honeypot, проверка полей и честный ответ. Успех не имитируем.
 */

import { NextResponse } from "next/server";
import { getTelegramUrl, getTrustedClientIp } from "./config";
import { formResultPage } from "./form-page";
import { checkRateLimit } from "./rate-limit";
import type { LeadSubmitResult } from "./types";

interface SubmissionOptions<T> {
  /** Котёл лимитера: у каждой формы свой. */
  scope: string;
  maxBytes: number;
  /** Приводит тело к проверенному объекту либо возвращает null. */
  parse: (payload: unknown) => T | null;
  /** Поля обычной HTML-формы (скрипты не загрузились) → тело, которое ждёт `parse`. */
  fromForm: (fields: Record<string, string>) => unknown;
  submit: (data: T, clientIp?: string) => Promise<LeadSubmitResult>;
  invalidMessage: string;
}

export async function handleSubmission<T>(
  request: Request,
  { scope, maxBytes, parse, fromForm, submit, invalidMessage }: SubmissionOptions<T>,
): Promise<NextResponse> {
  const isHtmlForm = (request.headers.get("content-type") ?? "").startsWith(
    "application/x-www-form-urlencoded",
  );
  const reply = (body: LeadSubmitResult, status: number) =>
    isHtmlForm
      ? new NextResponse(formResultPage(body, getTelegramUrl()), {
          status,
          headers: { "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-store" },
        })
      : NextResponse.json(
          body.status === "not_launched" ? { ...body, telegram_url: getTelegramUrl() } : body,
          { status },
        );
  const fail = (message: string, status: number, retryAfter?: string) => {
    const response = reply({ status: "error", message }, status);
    if (retryAfter) response.headers.set("Retry-After", retryAfter);
    return response;
  };

  const tooLarge = "Заявка слишком большая. Попробуйте сократить текст.";
  if (Number(request.headers.get("content-length") ?? "0") > maxBytes) return fail(tooLarge, 413);

  let payload: unknown;
  try {
    const raw = await request.text();
    if (Buffer.byteLength(raw, "utf8") > maxBytes) return fail(tooLarge, 413);
    payload = isHtmlForm ? fromForm(Object.fromEntries(new URLSearchParams(raw))) : JSON.parse(raw);
  } catch {
    return fail("Некорректный JSON", 400);
  }

  const limit = await checkRateLimit(scope, request.headers);
  if (!limit.allowed) {
    return fail(
      "Слишком много заявок. Попробуйте через несколько минут.",
      429,
      String(limit.retryAfter),
    );
  }

  // Honeypot: скрытое поле заполняют только боты. Отвечаем «успехом»,
  // но в бэкенд не идём. Лимит при этом уже израсходован.
  const trap =
    typeof payload === "object" && payload !== null
      ? (payload as { trap_field?: unknown }).trap_field
      : undefined;
  if (typeof trap === "string" && trap.trim() !== "") {
    return reply({ status: "submitted" }, 201);
  }

  const data = parse(payload);
  if (data === null) return fail(invalidMessage, 422);

  // IP клиента — только из заголовка, заданного оператором платформы.
  const result = await submit(data, getTrustedClientIp(request.headers) ?? undefined);

  if (result.status === "not_launched") {
    return reply({ status: "not_launched" }, 200);
  }
  if (result.status === "error") {
    // 422/429 пробрасываем как есть, остальное — 502 с фиксированным текстом.
    const status = result.httpStatus === 422 || result.httpStatus === 429 ? result.httpStatus : 502;
    return fail(result.message ?? "Бэкенд недоступен", status, result.retryAfter);
  }
  return reply({ status: "submitted" }, 201);
}
