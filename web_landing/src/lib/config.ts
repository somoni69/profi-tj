/**
 * Конфигурация из env. Значения читаются в момент вызова (удобно для тестов).
 *
 * Здесь же — проверки, которым нельзя доверять «на входе»:
 * - IP клиента принимается только из заголовка, который оператор платформы
 *   указал в NEXT_PUBLIC_TRUSTED_IP_HEADER (клиентский X-Forwarded-For не
 *   форвардится: иначе лимиты бэкенда обходятся подменой адреса);
 * - URL изображений проверяется по allowlist доменов из env;
 * - Telegram-ссылка допускается только со схемой https и доменом t.me.
 */

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const IPV4_PATTERN = /^(\d{1,3}\.){3}\d{1,3}$/;
const IPV6_PATTERN = /^[0-9a-f:]+$/i;

export function getApiBaseUrl(): string | null {
  const raw = process.env.NEXT_PUBLIC_API_URL?.trim();
  if (!raw) {
    // Production-сборка платформы (Vercel) без API URL не имеет права молча
    // уйти в демо-данные: сайт с выдуманными анкетами в индексе — хуже
    // падающей сборки. В локальной разработке demo-режим сохраняется.
    if (process.env.VERCEL_ENV === "production") {
      throw new Error(
        "NEXT_PUBLIC_API_URL не задан в production (VERCEL_ENV=production): " +
          "деплой остановлен, чтобы не публиковать демо-каталог как боевой.",
      );
    }
    return null;
  }
  return raw.replace(/\/+$/, "");
}

export function getSiteUrl(): string {
  const raw = process.env.NEXT_PUBLIC_SITE_URL?.trim();
  return (raw || "https://profi.tj").replace(/\/+$/, "");
}

/** Telegram-ссылка: только https и только t.me/telegram.me (иначе в href попадёт произвольная схема). */
export function getTelegramUrl(): string | null {
  const raw = process.env.NEXT_PUBLIC_TELEGRAM_URL?.trim();
  if (!raw) return null;

  try {
    const url = new URL(raw);
    if (url.protocol !== "https:") return null;
    if (url.hostname !== "t.me" && url.hostname !== "telegram.me") return null;
    return url.toString();
  } catch {
    return null;
  }
}

/** Домены своих медиа: API и публичный бакет. Не заданы → ничего не разрешено. */
export function mediaHosts(): string[] {
  const hosts = [process.env.NEXT_PUBLIC_API_URL, process.env.NEXT_PUBLIC_MEDIA_URL]
    .map((raw) => {
      try {
        return raw?.trim() ? new URL(raw.trim()).hostname : null;
      } catch {
        return null;
      }
    })
    .filter((host): host is string => host !== null);

  return [...new Set(hosts)];
}

/** Изображение разрешено только с наших доменов (next/image иначе бросает исключение на SSR). */
export function isAllowedMediaUrl(url: string | null | undefined): boolean {
  if (!url) return false;

  try {
    const parsed = new URL(url, "https://profi.tj");
    // Только https: схема соответствует remotePatterns в next.config.ts.
    if (parsed.protocol !== "https:") return false;
    return mediaHosts().includes(parsed.hostname);
  } catch {
    return false;
  }
}

export function isUuid(value: string | null | undefined): boolean {
  return typeof value === "string" && UUID_PATTERN.test(value);
}

export function isValidIp(value: string | null | undefined): boolean {
  if (typeof value !== "string" || value.length > 45) return false;
  if (IPV4_PATTERN.test(value)) {
    return value.split(".").every((part) => Number(part) <= 255);
  }
  return value.includes(":") && IPV6_PATTERN.test(value);
}

/**
 * Заголовки для бэкенда от сервера сайта. По общему секрету SITE_API_KEY он
 * верит IP гостя; без секрета все гости делили бы лимит адреса Vercel.
 * В браузере переменной нет, и заголовки не уходят.
 */
export function siteServerHeaders(clientIp?: string | null): Record<string, string> {
  const key = process.env.SITE_API_KEY?.trim();
  if (!key) return {};
  return {
    "X-Profi-Site-Key": key,
    ...(isValidIp(clientIp) ? { "X-Profi-Client-Ip": clientIp as string } : {}),
  };
}

/**
 * IP клиента — только из заголовка, заданного оператором платформы.
 * Без NEXT_PUBLIC_TRUSTED_IP_HEADER IP не передаём вовсе: бэкенд всё равно
 * ограничивает по своему ключу и по номеру телефона.
 */
export function getTrustedClientIp(headers: Headers): string | null {
  const headerName = process.env.NEXT_PUBLIC_TRUSTED_IP_HEADER?.trim();
  if (!headerName) return null;

  const raw = headers.get(headerName)?.trim();
  if (!raw) return null;

  // Если это X-Forwarded-For, берём последний элемент цепочки: его добавил
  // ближайший к нам прокси, а не клиент.
  const candidate = raw.split(",").pop()?.trim() ?? "";
  return isValidIp(candidate) ? candidate : null;
}
