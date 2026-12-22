import type { AdminData, DeskStats } from "./types";

/**
 * Сколько новых лидов. Сервер отдаёт последние N строк, новые — первыми:
 * если все показанные новые, а всего строк больше, честно пишем «N+».
 */
export function newLeadsCount(data: AdminData): string | number {
  const fresh = data.leads.filter((lead) => lead.status === "new").length;
  const truncated = (data.totals?.leads ?? 0) > data.leads.length;
  return truncated && fresh > 0 && fresh === data.leads.length ? `${fresh}+` : fresh;
}

export function queueCounts(data: AdminData, stats: DeskStats): Partial<Record<string, string | number>> {
  return {
    "/verifications": stats.pendingKyc,
    "/reports": stats.openReports,
    "/leads": newLeadsCount(data),
  };
}
