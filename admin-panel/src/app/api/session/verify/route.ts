import { ADMIN_COOKIE, adminCookieOptions, backend, passthrough } from "@/lib/admin-backend";
import { cookies } from "next/headers";

export async function POST(request: Request): Promise<Response> {
  const body = await request.text();
  const response = await backend("/api/v1/admin/verify", { method: "POST", body });

  if (!response.ok) return passthrough(response);

  const payload = (await response.json()) as { data?: { token?: string } };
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
