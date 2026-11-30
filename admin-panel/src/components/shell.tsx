"use client";

import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { useEffect, useState, type ReactNode } from "react";
import { clearSession, readSession, type AdminSession } from "@/lib/session";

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

export function DeskShell({ children }: { children: ReactNode }) {
  const router = useRouter();
  const pathname = usePathname();
  const [session, setSession] = useState<AdminSession | null | undefined>(undefined);

  useEffect(() => {
    setSession(readSession());
  }, []);

  useEffect(() => {
    if (session === null) router.replace("/login");
  }, [session, router]);

  if (!session) {
    return <div className="min-h-screen bg-slate-50" />;
  }

  return (
    <div className="min-h-screen lg:grid lg:grid-cols-[240px_1fr]">
      <aside className="bg-navy text-white lg:min-h-screen">
        <div className="flex items-center justify-between px-5 py-5 lg:block">
          <div>
            <p className="text-xs tracking-[0.18em] text-blue-200 uppercase">Profi TJ</p>
            <p className="mt-1 text-lg font-semibold">Админка</p>
          </div>
        </div>
        <nav className="flex gap-1 overflow-x-auto px-3 pb-4 lg:block lg:space-y-1 lg:px-3">
          {NAV.map((item) => {
            const active = pathname === item.href;
            return (
              <Link
                key={item.href}
                href={item.href}
                className={`block shrink-0 rounded-lg px-3 py-2 text-sm ${
                  active ? "bg-white/10 text-white" : "text-slate-300 hover:bg-white/5 hover:text-white"
                }`}
              >
                {item.label}
              </Link>
            );
          })}
        </nav>
      </aside>
      <div className="min-w-0">
        <div className="flex items-center justify-between border-b border-line bg-white px-6 py-3">
          <p className="text-sm text-muted">
            Демо-режим · код входа 1111 · боевая модерация на сервере остаётся в Filament
          </p>
          <button
            type="button"
            className="text-sm font-medium text-navy"
            onClick={() => {
              clearSession();
              router.replace("/login");
            }}
          >
            Выйти · {session.name}
          </button>
        </div>
        <main className="px-6 py-6">{children}</main>
      </div>
    </div>
  );
}
