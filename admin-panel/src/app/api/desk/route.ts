import { ADMIN_COOKIE, backend, passthrough } from "@/lib/admin-backend";
import { cookies } from "next/headers";

export async function GET(): Promise<Response> {
  // Панель запрашивает стол вместе с сессией: без cookie до Laravel не ходим.
  const jar = await cookies();
  if (!jar.get(ADMIN_COOKIE)?.value) {
    return Response.json({ message: "Нужна авторизация." }, { status: 401 });
  }

  const response = await backend("/api/v1/admin/desk");
  return passthrough(response);
}
