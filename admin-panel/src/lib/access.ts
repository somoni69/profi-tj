const MODERATOR_SECTIONS = new Set(["/", "/orders", "/reports", "/masters"]);

/** Какие разделы открыты роли: по этому же списку строятся меню и ссылки. */
export function canOpen(role: "admin" | "moderator", href: string): boolean {
  return role === "admin" || MODERATOR_SECTIONS.has(href);
}
