"use client";

import { usePathname, useRouter } from "next/navigation";
import { useEffect, useState, type ReactNode } from "react";
import { queueCounts } from "@/lib/queues";
import {
  dismissNotice,
  fetchDesk,
  loadDesk,
  notify,
  refreshStaleDesk,
  resetDesk,
  useAdminData,
  useAdminNotice,
  useAdminStats,
  useDeskFreshness,
} from "@/lib/store";
import { Logo } from "./Logo";
import { NAV_GROUPS, NavList } from "./nav";
import { Button } from "./ui";

interface AdminSession {
  name: string;
  phone: string;
  role: "admin" | "moderator";
}

const MODERATOR_NAV = new Set(["/", "/orders", "/reports", "/masters"]);

// Разделы, где модератор должен увидеть «нет доступа», а не быть молча уведённым на «/».
const ACCESS_MESSAGE_PAGES = new Set(["/journal"]);

// Время в панели — по Душанбе, где бы ни сидел оператор.
const CLOCK = new Intl.DateTimeFormat("ru-RU", { hour: "2-digit", minute: "2-digit", timeZone: "Asia/Dushanbe" });

export function DeskShell({ children }: { children: ReactNode }) {
  const router = useRouter();
  const pathname = usePathname();
  const [session, setSession] = useState<AdminSession | null | undefined>(undefined);
  // 503 — API_URL не задан; остальное — сбой, который может пройти сам.
  const [offline, setOffline] = useState<"unconfigured" | "down" | null>(null);
  const [menuOpen, setMenuOpen] = useState(false);
  const notice = useAdminNotice();
  const data = useAdminData();
  const stats = useAdminStats();
  const freshness = useDeskFreshness();

  useEffect(() => {
    let cancelled = false;
    // Данные стола запрашиваем параллельно с сессией, применяем только после неё.
    const desk = fetchDesk();
    desk.catch(() => {});
    void fetch("/api/session", { headers: { Accept: "application/json" } })
      .then(async (response) => {
        if (cancelled) return;
        if (response.status === 503) {
          setOffline("unconfigured");
          setSession(null);
          return;
        }
        // На вход уводим только без прав: 429 и 5xx сессию не отменяют.
        if (!response.ok && response.status !== 401 && response.status !== 403) {
          setOffline("down");
          setSession(null);
          return;
        }
        if (!response.ok) {
          setSession(null);
          return;
        }
        const payload = (await response.json()) as { data: AdminSession };
        setSession(payload.data);
        void loadDesk(desk);
      })
      .catch(() => {
        if (!cancelled) {
          setOffline("down");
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

  // Мобильное меню закрывается при смене маршрута. Состояние правим прямо
  // во время рендера (официальный приём React для «props изменились»):
  // setState в эффекте на [pathname] давал каскадный рендер
  // (правило react-hooks/set-state-in-effect из eslint-config-next 16).
  const [lastPathname, setLastPathname] = useState(pathname);
  if (pathname !== lastPathname) {
    setLastPathname(pathname);
    setMenuOpen(false);
  }

  useEffect(() => {
    if (!menuOpen) return;
    function onKeyDown(event: KeyboardEvent) {
      if (event.key === "Escape") setMenuOpen(false);
    }
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [menuOpen]);

  useEffect(() => {
    if (
      session &&
      session.role !== "admin" &&
      !MODERATOR_NAV.has(pathname) &&
      !ACCESS_MESSAGE_PAGES.has(pathname)
    ) {
      router.replace("/");
    }
  }, [session, pathname, router]);

  // Вкладка открыта весь день: при возврате и при смене раздела старые строки обновляем.
  const signedIn = Boolean(session);
  useEffect(() => {
    if (signedIn) refreshStaleDesk();
  }, [signedIn, pathname]);

  useEffect(() => {
    if (!signedIn) return;
    function onVisible() {
      if (document.visibilityState === "visible") refreshStaleDesk();
    }
    document.addEventListener("visibilitychange", onVisible);
    return () => document.removeEventListener("visibilitychange", onVisible);
  }, [signedIn]);

  async function logout() {
    resetDesk();
    try {
      await fetch("/api/session", { method: "DELETE" });
    } catch {
      // Cookie httpOnly: без сервера её не стереть, поэтому не изображаем выход.
      notify({ text: "Не удалось выйти: нет связи с сервером.", tone: "error" });
      void loadDesk();
      return;
    }
    router.replace("/login");
  }

  if (offline === "down") {
    return (
      <div className="flex min-h-screen items-center justify-center bg-white px-6">
        <div role="alert" className="max-w-md rounded-2xl border border-line bg-white p-8 text-center">
          <h1 className="text-lg font-semibold text-navy">Сервер недоступен</h1>
          <p className="mt-3 text-sm text-muted">Сессия сохранена. Подождите немного и попробуйте снова.</p>
          <div className="mt-4 flex justify-center">
            <Button onClick={() => window.location.reload()}>Повторить</Button>
          </div>
        </div>
      </div>
    );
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

  const groups =
    session.role === "admin"
      ? NAV_GROUPS
      : NAV_GROUPS.map((group) => ({
          ...group,
          items: group.items.filter((item) => MODERATOR_NAV.has(item.href)),
        })).filter((group) => group.items.length > 0);
  const roleLabel = session.role === "admin" ? "Администратор" : "Модератор · мастера, заказы, жалобы";

  // Журнал действий грузится сам по себе, у него своя кнопка «Обновить».
  const loadedAt = pathname !== "/journal" && freshness.loadedAt !== null ? CLOCK.format(freshness.loadedAt) : null;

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

      {menuOpen ? (
        <button
          type="button"
          className="nav-backdrop fixed inset-x-0 top-16 bottom-0 z-30 bg-navy/40 opacity-100 md:hidden"
          aria-label="Закрыть меню"
          onClick={() => setMenuOpen(false)}
        />
      ) : null}

      <aside
        id="admin-nav"
        className={`nav-drawer fixed top-16 bottom-0 left-0 z-40 w-72 overflow-y-auto border-r border-line bg-white md:sticky md:top-0 md:h-screen md:w-auto md:translate-x-0 md:visible ${
          menuOpen ? "translate-x-0" : "invisible -translate-x-full"
        }`}
      >
        <div className="hidden px-5 py-5 md:block">
          <Logo className="h-9 w-auto" />
          <p className="mt-3 text-xs font-medium tracking-[0.16em] text-muted uppercase">Админка</p>
        </div>
        <nav aria-label="Разделы админки" className="px-3 py-3 md:pt-0">
          <NavList groups={groups} pathname={pathname} counts={queueCounts(data, stats)} />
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
        <div className="flex min-h-11 items-center justify-between gap-3 border-b border-line bg-white px-4 text-sm font-medium text-navy md:px-6 md:py-3">
          <p className="min-w-0 md:rounded-lg md:border md:border-line md:bg-slate-50 md:px-3 md:py-1.5">
            {roleLabel}
          </p>
          <div className="flex shrink-0 items-center gap-5">
            {loadedAt ? (
              <button
                type="button"
                className="min-h-11 text-muted transition-colors duration-150 hover:text-primary disabled:opacity-60 md:min-h-0"
                disabled={freshness.refreshing}
                onClick={() => void loadDesk()}
              >
                {freshness.refreshing ? "Обновляем…" : (
                  <>
                    Обновить <span className="sr-only">данные, загружены в</span> <span aria-hidden="true">· </span><span className="tabular-nums">{loadedAt}</span>
                  </>
                )}
              </button>
            ) : null}
            <button
              type="button"
              className="hidden transition-colors duration-150 hover:text-primary md:block"
              onClick={logout}
            >
              Выйти · {session.name}
            </button>
          </div>
        </div>
        {/* Липкий блок: действие нажимают внизу длинного списка, ответ должен быть виден там же. */}
        <div className="sticky top-16 z-20 md:top-0">
          {notice ? (
            <div
              role={notice.tone === "error" ? "alert" : "status"}
              className={`flex items-start justify-between gap-3 border-b border-line px-4 py-2 text-sm font-medium md:px-6 ${
                notice.tone === "error"
                  ? "bg-danger-light text-danger-text"
                  : "bg-success-light text-success-text"
              }`}
            >
              <span>{notice.text}</span>
              <button
                type="button"
                className="shrink-0 underline"
                onClick={dismissNotice}
              >
                Скрыть
              </button>
            </div>
          ) : null}
          {loadedAt && freshness.failed ? (
            <div
              role="alert"
              className="flex items-start justify-between gap-3 border-b border-line bg-accent-light px-4 py-2 text-sm font-medium text-amber-800 md:px-6"
            >
              <span>Список не обновился. Показаны данные на {loadedAt}.</span>
              <button type="button" className="shrink-0 underline" onClick={() => void loadDesk()}>
                Повторить
              </button>
            </div>
          ) : null}
        </div>
        <main key={pathname} className="page-enter px-4 py-4 md:px-6 md:py-6">
          {children}
        </main>
      </div>
    </div>
  );
}
