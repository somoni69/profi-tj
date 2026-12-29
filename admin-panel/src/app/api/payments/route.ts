import { ADMIN_COOKIE, backend, passthrough } from "@/lib/admin-backend";
import { cookies } from "next/headers";

/** Включён ли приём оплаты. Только для admin: модератор деньги не ведёт. */
export async function GET(): Promise<Response> {
  const jar = await cookies();
  if (!jar.get(ADMIN_COOKIE)?.value) {
    return Response.json({ message: "Нужна авторизация." }, { status: 401 });
  }

  const me = await backend("/api/v1/admin/me");
  if (!me.ok) return passthrough(me);
  const session = (await me.json().catch(() => null)) as { data?: { role?: string } } | null;
  if (session?.data?.role !== "admin") {
    return Response.json({ message: "Недостаточно прав." }, { status: 403 });
  }

  const plans = await backend("/api/v1/plans");
  const payload = plans.ok
    ? ((await plans.json().catch(() => null)) as { data?: { payments_enabled?: unknown } } | null)
    : null;
  const enabled = payload?.data?.payments_enabled;
  if (typeof enabled !== "boolean") {
    return Response.json({ message: "Состояние оплаты неизвестно." }, { status: 502 });
  }
  return Response.json({ data: { paymentsEnabled: enabled } }, { headers: { "Cache-Control": "no-store" } });
}
