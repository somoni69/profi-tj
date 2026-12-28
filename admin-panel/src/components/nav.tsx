import Link from "next/link";

export interface NavItem {
  href: string;
  label: string;
  /** Путь SVG-иконки 24×24, только обводка. */
  icon: string;
}

export interface NavGroup {
  title: string | null;
  items: NavItem[];
}

export const NAV_GROUPS: NavGroup[] = [
  {
    title: null,
    items: [{ href: "/", label: "Обзор", icon: "M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z" }],
  },
  {
    title: "Очереди",
    items: [
      { href: "/requests", label: "Заявки", icon: "M4 5h16v11H9l-5 4zM8 9h8M8 12h5" },
      { href: "/masters", label: "Мастера", icon: "M9 4a4 4 0 1 0 0 8 4 4 0 0 0 0-8M3 20c0-3 3-5 6-5s6 2 6 5M16 11l2 2 4-4" },
      { href: "/verifications", label: "Проверка", icon: "M6 3h12v18H6zM12 8a3 3 0 1 0 0 6 3 3 0 0 0 0-6M9 17h6" },
      { href: "/reports", label: "Жалобы", icon: "M5 21V4M5 4h12l-2 4 2 4H5" },
      { href: "/leads", label: "Лиды", icon: "M9 4a4 4 0 1 0 0 8 4 4 0 0 0 0-8M3 20c0-3 3-5 6-5s6 2 6 5M18 8v6M15 11h6" },
    ],
  },
  {
    title: "Сервис",
    items: [
      { href: "/orders", label: "Заказы", icon: "M6 4h12v17H6zM9 2h6v4H9zM9 11h6M9 15h6" },
      { href: "/users", label: "Пользователи", icon: "M9 4a4 4 0 1 0 0 8 4 4 0 0 0 0-8M2 20c0-3 3-5 7-5s7 2 7 5M16 4a4 4 0 0 1 0 8M18 15c3 .5 4 2.5 4 5" },
      { href: "/categories", label: "Категории", icon: "M4 6h16M4 12h16M4 18h10" },
    ],
  },
  {
    title: "Деньги",
    items: [
      { href: "/purchases", label: "Оплаты", icon: "M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6" },
    ],
  },
  {
    title: "Контроль",
    items: [{ href: "/journal", label: "Журнал действий", icon: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18M12 7v5l3 2" }],
  },
];

export function NavIcon({ path, className = "h-5 w-5" }: { path: string; className?: string }) {
  return (
    <svg
      aria-hidden="true"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.7"
      strokeLinecap="round"
      strokeLinejoin="round"
      className={`shrink-0 ${className}`}
    >
      <path d={path} />
    </svg>
  );
}

export function NavList({
  groups,
  pathname,
  counts,
}: {
  groups: NavGroup[];
  pathname: string;
  /** Сколько ждёт решения; ноль не показываем. */
  counts: Partial<Record<string, string | number>>;
}) {
  return (
    <>
      {groups.map((group) => (
        <div key={group.title ?? "top"} className="mt-4 first:mt-0">
          {group.title ? (
            <p className="px-3 pb-1 text-xs font-medium tracking-[0.12em] text-muted uppercase">{group.title}</p>
          ) : null}
          <ul className="space-y-0.5">
            {group.items.map((item) => {
              const active = pathname === item.href;
              const count = counts[item.href];
              return (
                <li key={item.href}>
                  <Link
                    href={item.href}
                    aria-current={active ? "page" : undefined}
                    className={`flex items-center gap-3 rounded-lg px-3 py-3 text-sm font-medium transition-colors duration-150 ease-out md:py-2 ${
                      active ? "bg-primary-light text-primary-dark" : "text-navy hover:bg-slate-100"
                    }`}
                  >
                    <NavIcon path={item.icon} className={`h-5 w-5 ${active ? "text-primary" : "text-muted"}`} />
                    <span className="min-w-0 flex-1 truncate">{item.label}</span>
                    {count ? (
                      <>
                        <span className="sr-only">, ждут решения:</span>
                        <span className="rounded-full bg-accent-light px-2 py-0.5 text-xs font-semibold text-amber-800 tabular-nums ring-1 ring-amber-200">
                          {count}
                        </span>
                      </>
                    ) : null}
                  </Link>
                </li>
              );
            })}
          </ul>
        </div>
      ))}
    </>
  );
}
