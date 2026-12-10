"use client";

import Link from "next/link";
import { loadDesk, useAdminStats, useAdminStatus } from "@/lib/store";
import { DeskState, PageHeader } from "./ui";
export function DashboardView() {
  const stats = useAdminStats();
  const status = useAdminStatus();
  const cards = [
    { href: "/verifications", label: "Новые KYC-заявки", value: String(stats.pendingKyc), hint: "Ожидают проверки паспорта" },
    { href: "/orders", label: "Заказы за сегодня", value: String(stats.ordersToday), hint: "Созданные сегодня" },
    { href: "/invoices", label: "Пополнения за сегодня", value: `${stats.topupsToday} TJS`, hint: "Оплаченные счета" },
    { href: "/reports", label: "Открытые жалобы", value: String(stats.openReports), hint: "UGC-модерация" },
  ];

  return (
    <>
      <PageHeader title="Обзор" hint="Счётчики с сервера. Фото паспорта здесь не показываются." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
        <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
          {cards.map((card) => (
            <Link
              key={card.href}
              href={card.href}
              className="rounded-2xl bg-white p-5 ring-1 ring-line transition-colors duration-150 ease-[cubic-bezier(0.23,1,0.32,1)] hover:bg-primary-light"
            >
              <p className="text-sm text-muted">{card.label}</p>
              <p className="mt-2 text-3xl font-semibold tracking-tight text-navy">{card.value}</p>
              <p className="mt-2 text-sm text-muted">{card.hint}</p>
            </Link>
          ))}
        </div>
      </DeskState>
    </>
  );
}
