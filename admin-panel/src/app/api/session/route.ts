import { ADMIN_COOKIE, backend, passthrough } from "@/lib/admin-backend";
import { cookies } from "next/headers";

export async function GET(): Promise<Response> {
  const jar = await cookies();
  if (!jar.get(ADMIN_COOKIE)?.value) {
    return Response.json({ message: "Нужна авторизация." }, { status: 401 });
  }

  const response = await backend("/api/v1/admin/me");
  return passthrough(response);
}

export async function DELETE(): Promise<Response> {
  const response = await backend("/api/v1/admin/logout", { method: "POST" });
  const jar = await cookies();
  jar.delete(ADMIN_COOKIE);
  if (response.status === 503) return passthrough(response);
  return new Response(null, { status: 204 });
}
