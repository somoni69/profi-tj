import { cookies } from "next/headers";
import { DESK_LISTS } from "./types";

export const ADMIN_COOKIE = "profi_admin_token";

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const IPV4_PATTERN = /^(\d{1,3}\.){3}\d{1,3}$/;
const IPV6_PATTERN = /^[0-9a-f:]+$/i;

const POST_ACTIONS: Record<string, readonly string[]> = {
  users: ["block", "unblock"],
  orders: ["cancel"],
  verifications: ["approve", "reject"],
  reports: ["resolve", "dismiss"],
  leads: ["contacted"],
  requests: ["contacted"],
};

const REQUEST_TIMEOUT_MS = 15_000;

const OTP_WINDOW_MS = 10 * 60 * 1000;
const OTP_MAX_IP = 5;
const OTP_MAX_ANON = 20;

type Bucket = { count: number; resetAt: number };
const otpBuckets = new Map<string, Bucket>();

/** Счётчики живут в памяти процесса: без уборки карта растёт при смене IP. */
function purgeExpiredBuckets(now: number): void {
  if (otpBuckets.size < 1000) return;
  for (const [key, bucket] of otpBuckets) {
    if (bucket.resetAt <= now) otpBuckets.delete(key);
  }
}

export function resetAdminOtpLimit(): void {
  otpBuckets.clear();
}

function isValidIp(value: string): boolean {
  if (value.length > 45) return false;
  if (IPV4_PATTERN.test(value)) {
    return value.split(".").every((part) => Number(part) <= 255);
  }
  return value.includes(":") && IPV6_PATTERN.test(value);
}

/** IP только из заголовка платформы. Клиентский X-Forwarded-For не читаем. */
export function trustedClientIp(headers: Headers): string | null {
  const headerName = process.env.TRUSTED_IP_HEADER?.trim();
  if (!headerName) return null;
  const raw = headers.get(headerName)?.trim();
  if (!raw) return null;
  const candidate = raw.split(",").pop()?.trim() ?? "";
  return isValidIp(candidate) ? candidate : null;
}

export function checkAdminOtpLimit(headers: Headers): { allowed: boolean; retryAfter: number } {
  const now = Date.now();
  purgeExpiredBuckets(now);
  const ip = trustedClientIp(headers);
  const key = ip ? `ip:${ip}` : "anon";
  const max = ip ? OTP_MAX_IP : OTP_MAX_ANON;
  const bucket = otpBuckets.get(key);
  if (!bucket || bucket.resetAt <= now) {
    otpBuckets.set(key, { count: 1, resetAt: now + OTP_WINDOW_MS });
    return { allowed: true, retryAfter: 0 };
  }
  bucket.count += 1;
  if (bucket.count > max) {
    return { allowed: false, retryAfter: Math.ceil((bucket.resetAt - now) / 1000) };
  }
  return { allowed: true, retryAfter: 0 };
}

export function isAllowedDeskAction(method: "POST" | "PATCH", path: string[]): boolean {
  if (path.some((part) => part === "" || part === "." || part === ".." || part.includes("/") || part.includes("\\"))) {
    return false;
  }
  const [resource, id, action] = path;
  if (!id || !UUID_PATTERN.test(id)) return false;
  if (method === "PATCH") return path.length === 2 && resource === "categories";
  if (path.length !== 3 || !action) return false;
  return POST_ACTIONS[resource]?.includes(action) ?? false;
}

const LIST_RESOURCES: readonly string[] = DESK_LISTS;

/** Чтение помимо самого стола: поиск по всей базе и фото паспорта. */
export function isAllowedDeskRead(path: string[]): boolean {
  if (path.length === 1) return LIST_RESOURCES.includes(path[0]);
  const [resource, id, action] = path;
  return path.length === 3 && resource === "verifications" && UUID_PATTERN.test(id) && action === "photos";
}

export function apiBase(): string | null {
  const url = process.env.API_URL?.trim().replace(/\/$/, "");
  return url ? url : null;
}

export function adminCookieOptions(): {
  httpOnly: true;
  sameSite: "lax";
  secure: boolean;
  path: "/";
  maxAge: number;
} {
  return {
    httpOnly: true,
    sameSite: "lax",
    secure: process.env.NODE_ENV === "production",
    path: "/",
    maxAge: 60 * 60 * 12,
  };
}

export async function backend(path: string, init: RequestInit = {}, clientIp?: string | null): Promise<Response> {
  const base = apiBase();
  if (!base) {
    return Response.json({ message: "API не настроен." }, { status: 503 });
  }

  const jar = await cookies();
  const token = jar.get(ADMIN_COOKIE)?.value;
  const headers = new Headers(init.headers);
  headers.set("Accept", "application/json");
  if (init.body) headers.set("Content-Type", "application/json");
  if (token) headers.set("Authorization", `Bearer ${token}`);
  if (clientIp) headers.set("X-Forwarded-For", clientIp);
  // По общему секрету бэкенд верит IP оператора: иначе попытки входа всех
  // считались бы на один адрес Vercel.
  const siteKey = process.env.SITE_API_KEY?.trim();
  if (siteKey) {
    headers.set("X-Profi-Site-Key", siteKey);
    if (clientIp) headers.set("X-Profi-Client-Ip", clientIp);
  }

  try {
    return await fetch(`${base}${path}`, {
      ...init,
      headers,
      cache: "no-store",
      signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
    });
  } catch (error) {
    // Laravel лежит или не отвечает: понятный 502 вместо необработанного исключения.
    console.error("admin: бэкенд недоступен", error);
    return Response.json({ message: "Сервер недоступен. Попробуйте ещё раз." }, { status: 502 });
  }
}

export async function passthrough(response: Response, stripToken = false): Promise<Response> {
  let body = await response.text();
  if (stripToken && body) {
    try {
      const payload = JSON.parse(body) as { data?: { token?: string } };
      if (payload.data && "token" in payload.data) {
        delete payload.data.token;
        body = JSON.stringify(payload);
      }
    } catch {
      // Ответ не JSON — отдаём как есть.
    }
  }
  return new Response(body, {
    status: response.status,
    headers: {
      "Content-Type": response.headers.get("Content-Type") ?? "application/json",
      "Cache-Control": "no-store",
      ...(response.headers.get("Retry-After")
        ? { "Retry-After": response.headers.get("Retry-After") as string }
        : {}),
    },
  });
}
