import { backend, checkAdminOtpLimit, passthrough, trustedClientIp } from "@/lib/admin-backend";

const MAX_BODY_BYTES = 4096;

export async function POST(request: Request): Promise<Response> {
  const body = await request.text();
  if (body.length > MAX_BODY_BYTES) {
    return Response.json({ message: "Слишком большое тело." }, { status: 413 });
  }

  const limit = checkAdminOtpLimit(request.headers);
  if (!limit.allowed) {
    return Response.json(
      { message: "Слишком много запросов кода." },
      { status: 429, headers: { "Retry-After": String(limit.retryAfter) } },
    );
  }

  const response = await backend("/api/v1/admin/otp", { method: "POST", body }, trustedClientIp(request.headers));
  return passthrough(response);
}
