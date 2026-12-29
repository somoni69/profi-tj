import { canOpen } from "./access";
import type { AdminData, ReportRow } from "./types";

export interface ReportLink {
  href: string;
  label: string;
}

const REMOVED = "Объект удалён";
const PERSON_LABEL: Record<string, string> = {
  user: "Открыть пользователя",
  order: "Открыть клиента",
  review: "Открыть автора отзыва",
};

/** Поиск по полному id находит одну строку: тёзки и одинаковые заказы не мешают. */
function searchHref(section: string, id: string): string {
  return `${section}?${new URLSearchParams({ q: id, id })}`;
}

/**
 * Куда перейти с жалобы. Анкета есть не у каждого, поэтому ссылка на неё
 * появляется, только если мастер среди загруженных строк.
 */
export function reportLinks(row: ReportRow, data: AdminData, role: "admin" | "moderator"): ReportLink[] {
  const links: ReportLink[] = [];
  const { targetType, targetId, targetUserId } = row;

  if (targetType === "order" && targetId && row.target !== REMOVED && canOpen(role, "/orders")) {
    links.push({ href: searchHref("/orders", targetId), label: "Открыть заказ" });
  }
  if (!targetType || !targetUserId) return links;

  if (canOpen(role, "/users")) {
    links.push({ href: searchHref("/users", targetUserId), label: PERSON_LABEL[targetType] ?? "Открыть пользователя" });
  }
  if (data.masters?.some((item) => item.id === targetUserId) && canOpen(role, "/masters")) {
    links.push({ href: searchHref("/masters", targetUserId), label: "Открыть анкету мастера" });
  }
  return links;
}
