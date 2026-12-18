import { backend, passthrough } from "@/lib/admin-backend";
import { buildJournalQuery } from "@/lib/journal";

/**
 * Прокси к журналу действий: cookie profi_admin_token и cache: "no-store"
 * добавляет backend(), тело отдаём бэкенда без изменений.
 */
export async function GET(request: Request): Promise<Response> {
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
