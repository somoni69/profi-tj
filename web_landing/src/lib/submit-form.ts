import type { LeadSubmitResult } from "./types";

/** Дольше ждать бессмысленно: на обрыве связи запрос иначе висит минутами. */
const TIMEOUT_MS = 25_000;

/** Отправка формы сайта. Никогда не бросает: любой сбой — честный текст для человека. */
export async function submitForm(url: string, body: unknown): Promise<LeadSubmitResult> {
  let response: Response;
  try {
    response = await fetch(url, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout?.(TIMEOUT_MS),
    });
  } catch {
    return {
      status: "error",
      message: "Нет связи с сервером. Проверьте интернет и отправьте ещё раз.",
    };
  }
  try {
    return (await response.json()) as LeadSubmitResult;
  } catch {
    // Вместо ответа сайта пришла страница ошибки хостинга.
    return { status: "error", message: "Сервис временно недоступен. Попробуйте позже." };
  }
}
