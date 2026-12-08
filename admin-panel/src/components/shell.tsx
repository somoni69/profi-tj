"use client";

import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { useEffect, useState, type ReactNode } from "react";
import { loadDesk, resetDesk, useAdminNotice } from "@/lib/store";
import { Logo } from "./Logo";

interface AdminSession {
  name: string;
  phone: string;
  role: "admin" | "moderator";
}

const NAV = [
  { href: "/", label: "Обзор" },
  { href: "/users", label: "Пользователи" },
  { href: "/categories", label: "Категории" },
  { href: "/orders", label: "Заказы" },
  { href: "/verifications", label: "Паспорта" },
  { href: "/reports", label: "Жалобы" },
  { href: "/leads", label: "Лиды" },
  { href: "/invoices", label: "Счета" },
  { href: "/ledger", label: "Журнал" },
];

const MODERATOR_NAV = new Set(["/", "/orders", "/reports"]);

export function DeskShell({ children }: { children: ReactNode }) {
  const router = useRouter();
  const pathname = usePathname();
  const [session, setSession] = useState<AdminSession | null | undefined>(undefined);
  const [offline, setOffline] = useState(false);
  const [menuOpen, setMenuOpen] = useState(false);
  const notice = useAdminNotice();

  useEffect(() => {
    let cancelled = false;
    void fetch("/api/session", { headers: { Accept: "application/json" } })
      .then(async (response) => {
        if (cancelled) return;
        if (response.status === 503) {
          setOffline(true);
          setSession(null);
          return;
        }
        if (!response.ok) {
          setSession(null);
          return;
        }
        const payload = (await response.json()) as { data: AdminSession };
        setSession(payload.data);
        void loadDesk();
      })
      .catch(() => {
        if (!cancelled) {
          setOffline(true);
          setSession(null);
        }
      });
    return () => {
      cancelled = true;
    };
  }, []);

  useEffect(() => {
    if (session === null && !offline) router.replace("/login");
  }, [session, offline, router]);

  useEffect(() => {
    setMenuOpen(false);
  }, [pathname]);

  async function logout() {
    resetDesk();
    await fetch("/api/session", { method: "DELETE" });
    router.replace("/login");
  }

  if (offline) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-white px-6">
        <div className="max-w-md rounded-2xl border border-amber-200 bg-accent-light p-8 text-center">
          <h1 className="text-lg font-semibold text-navy">API админки не настроен</h1>
          <p className="mt-3 text-sm text-muted">
            Укажите серверный <code>API_URL</code> на Laravel. Пока его нет, панель не показывает данные.
            Модерация в Filament остаётся по адресу <code>/admin</code>.
          </p>
        </div>
      </div>
    );
  }

  if (!session) {
    return <div className="min-h-screen bg-white" />;
  }

  const nav = session.role === "admin" ? NAV : NAV.filter((item) => MODERATOR_NAV.has(item.href));
  const roleLabel = session.role === "admin" ? "Администратор" : "Модератор · заказы и жалобы";

  return (
    <div className="min-h-screen bg-slate-50 md:grid md:grid-cols-[240px_1fr]">
      <header className="sticky top-0 z-40 border-b border-line bg-white md:hidden">
        <div className="flex items-center justify-between gap-3 px-4 py-3">
          <Logo className="h-8 w-auto" />
          <button
            type="button"
            className="inline-flex h-10 w-10 items-center justify-center rounded-lg border border-line text-navy"
            aria-expanded={menuOpen}
            aria-controls="admin-nav"
            aria-label={menuOpen ? "Закрыть меню" : "Открыть меню"}
            onClick={() => setMenuOpen((open) => !open)}
          >
            <svg
              aria-hidden="true"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="1.8"
              strokeLinecap="round"
              className="h-6 w-6"
            >
              {menuOpen ? <path d="M6 6l12 12M18 6L6 18" /> : <path d="M4 7h16M4 12h16M4 17h16" />}
            </svg>
          </button>
        </div>
      </header>

      <button
        type="button"
        className={`nav-backdrop fixed inset-x-0 top-16 bottom-0 z-30 bg-navy/40 md:hidden ${
          menuOpen ? "opacity-100" : "pointer-events-none opacity-0"
        }`}
        aria-label="Закрыть меню"
        onClick={() => setMenuOpen(false)}
      />

      <aside
        id="admin-nav"
        className={`nav-drawer fixed top-16 bottom-0 left-0 z-40 w-72 overflow-y-auto border-r border-line bg-white md:static md:top-auto md:translate-x-0 ${
          menuOpen ? "translate-x-0" : "-translate-x-full"
        }`}
      >
        <div className="hidden px-5 py-5 md:block">
          <Logo className="h-9 w-auto" />
          <p className="mt-3 text-xs font-medium tracking-[0.16em] text-muted uppercase">Админка</p>
        </div>
        <nav aria-label="Разделы админки" className="space-y-1 px-3 py-3 md:pt-0">
          {nav.map((item) => {
            const active = pathname === item.href;
            return (
              <Link
                key={item.href}
                href={item.href}
                className={`block rounded-lg px-3 py-3 text-sm font-medium transition-colors duration-150 ease-[cubic-bezier(0.23,1,0.32,1)] md:py-2 ${
                  active ? "bg-primary-light text-primary" : "text-navy hover:text-primary"
                }`}
              >
                {item.label}
              </Link>
            );
          })}
          <button
            type="button"
            className="mt-2 w-full rounded-lg px-3 py-3 text-left text-sm font-medium text-navy hover:text-primary md:hidden"
            onClick={logout}
          >
            Выйти
          </button>
        </nav>
      </aside>

      <div className="min-w-0">
        <div className="hidden items-center justify-between border-b border-line bg-white px-6 py-3 md:flex">
          <p className="rounded-lg border border-line bg-slate-50 px-3 py-1.5 text-sm font-medium text-navy">
            {roleLabel}
          </p>
          <button
            type="button"
            className="text-sm font-medium text-navy transition-colors duration-150 hover:text-primary"
            onClick={logout}
          >
            Выйти · {session.name}
          </button>
        </div>
        <p className="border-b border-line bg-white px-4 py-2 text-sm font-medium text-navy md:hidden">
          {roleLabel}
        </p>
        {notice ? (
          <p role="status" className="border-b border-line bg-success-light px-4 py-2 text-sm font-medium text-success md:px-6">
            {notice}
          </p>
        ) : null}
        <main key={pathname} className="page-enter px-4 py-4 md:px-6 md:py-6">
          {children}
        </main>
      </div>
    </div>
  );
}
