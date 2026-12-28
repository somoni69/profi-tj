import type { AdminData, DeskStats } from "./types";

/**
 * Сколько новых строк в очереди. Сервер отдаёт последние N строк, новые — первыми:
 * если все показанные новые, а всего строк больше, честно пишем «N+».
 */
function freshCount(rows: { status: string }[], total = 0, waiting = "new"): string | number {
  const fresh = rows.filter((row) => row.status === waiting).length;
  return total > rows.length && fresh > 0 && fresh === rows.length ? `${fresh}+` : fresh;
}

export function newLeadsCount(data: AdminData): string | number {
  return freshCount(data.leads, data.totals?.leads);
}

export function newRequestsCount(data: AdminData): string | number {
  return freshCount(data.requests ?? [], data.totals?.requests);
}

export function newMastersCount(data: AdminData): string | number {
  return freshCount(data.masters ?? [], data.totals?.masters, "pending");
}

export function newPurchasesCount(data: AdminData): string | number {
  return freshCount(data.purchases ?? [], data.totals?.purchases, "pending");
}

export function queueCounts(data: AdminData, stats: DeskStats): Partial<Record<string, string | number>> {
  return {
    "/requests": newRequestsCount(data),
    "/reports": stats.openReports,
    "/leads": newLeadsCount(data),
    "/masters": newMastersCount(data),
    "/purchases": newPurchasesCount(data),
  };
}
