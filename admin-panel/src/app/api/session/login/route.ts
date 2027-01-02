import { ADMIN_COOKIE, adminCookieOptions, backend, checkAdminOtpLimit, passthrough, trustedClientIp } from "@/lib/admin-backend";
import { cookies } from "next/headers";

const MAX_BODY_BYTES = 4096;

export async function POST(request: Request): Promise<Response> {
  const body = await request.text();
  if (body.length > MAX_BODY_BYTES) {
    return Response.json({ message: "Слишком большое тело." }, { status: 413 });
  }

  const limit = checkAdminOtpLimit(request.headers);
  if (!limit.allowed) {
    return Response.json(
      { message: "Слишком много попыток входа. Подождите." },
      { status: 429, headers: { "Retry-After": String(limit.retryAfter) } },
    );
  }

  const response = await backend("/api/v1/admin/login", { method: "POST", body }, trustedClientIp(request.headers));

  if (!response.ok) return passthrough(response);

  const payload = (await response.json().catch(() => null)) as { data?: { token?: string } } | null;
  if (!payload || typeof payload !== "object") {
    return Response.json({ message: "Сервер вернул непонятный ответ." }, { status: 502 });
  }
  const token = payload.data?.token;
  if (!token) {
    return Response.json({ message: "Сервер не выдал сессию." }, { status: 502 });
  }

  const jar = await cookies();
  jar.set(ADMIN_COOKIE, token, adminCookieOptions());

  const data = { ...payload.data };
  delete data.token;

  return Response.json({ data });
}
