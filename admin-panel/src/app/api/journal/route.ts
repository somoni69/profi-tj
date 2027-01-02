import { ADMIN_COOKIE, backend, passthrough } from "@/lib/admin-backend";
import { buildJournalQuery } from "@/lib/journal";
import { cookies } from "next/headers";

/**
 * Прокси к журналу действий: cookie profi_admin_token и cache: "no-store"
 * добавляет backend(), тело отдаём бэкенда без изменений.
 */
export async function GET(request: Request): Promise<Response> {
  const jar = await cookies();
  if (!jar.get(ADMIN_COOKIE)?.value) {
    return Response.json(
      { message: "Нужна авторизация." },
      { status: 401, headers: { "Cache-Control": "no-store" } },
    );
  }

  const url = new URL(request.url);
  const query = buildJournalQuery(
    {
      action: url.searchParams.get("action") ?? "",
      targetType: url.searchParams.get("target_type") ?? "",
      actorId: url.searchParams.get("actor_id") ?? "",
      from: url.searchParams.get("from") ?? "",
      to: url.searchParams.get("to") ?? "",
    },
    Number(url.searchParams.get("page") ?? "1"),
  );

  const response = await backend(`/api/v1/admin/actions?${query}`);
  return passthrough(response);
}
