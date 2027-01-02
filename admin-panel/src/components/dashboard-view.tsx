"use client";

import Link from "next/link";
import type { ReactNode } from "react";
import { orderStatusLabel, reasonLabel } from "@/lib/labels";
import { newLeadsCount, newMastersCount, newRequestsCount } from "@/lib/queues";
import { loadDesk, useAdminData, useAdminRole, useAdminStats, useAdminStatus } from "@/lib/store";
import { Badge, DeskState, PageHeader } from "./ui";
import { toneForOrder } from "./view-tones";

const PREVIEW = 3;
const RECENT_ORDERS = 5;

interface QueueRow {
  id: string;
  title: string;
  meta: string;
}

function QueueCard({
  href,
  title,
  count,
  rows,
  empty,
}: {
  href: string;
  title: string;
  count: string | number;
  rows: QueueRow[];
  empty: string;
}) {
  const waiting = Boolean(count);
  return (
    <section aria-label={title} className="flex min-w-0 flex-col rounded-2xl bg-white ring-1 ring-line">
      <div className="flex items-center justify-between gap-3 border-b border-line px-4 py-3">
        <h3 className="text-sm font-semibold text-navy">{title}</h3>
        <span
          className={`text-2xl font-semibold tracking-tight tabular-nums ${waiting ? "text-accent-text" : "text-muted"}`}
        >
          {count}
        </span>
      </div>
      {rows.length === 0 ? (
        <p className="flex-1 px-4 py-4 text-sm text-muted">{empty}</p>
      ) : (
        <ul className="flex-1 divide-y divide-line">
          {rows.map((row) => (
            <li key={row.id} className="px-4 py-2.5">
              <p className="truncate text-sm font-medium text-navy">{row.title}</p>
              <p className="truncate text-xs text-muted">{row.meta}</p>
            </li>
          ))}
        </ul>
      )}
      <Link
        href={href}
        className="rounded-b-2xl border-t border-line px-4 py-3 text-sm font-semibold text-primary hover:bg-primary-light"
      >
        Открыть: {title.toLowerCase()}
      </Link>
    </section>
  );
}

function Metric({ href, label, value }: { href: string; label: string; value: ReactNode }) {
  return (
    <Link href={href} className="rounded-2xl bg-white p-4 ring-1 ring-line hover:bg-primary-light">
      <p className="text-sm text-muted">{label}</p>
      <p className="mt-1 text-2xl font-semibold tracking-tight text-navy tabular-nums">{value}</p>
    </Link>
  );
}

export function DashboardView() {
  const data = useAdminData();
  const stats = useAdminStats();
  const status = useAdminStatus();
  const isAdmin = useAdminRole() === "admin";

  const reports = data.reports
    .filter((row) => row.status === "pending")
    .slice(0, PREVIEW)
    .map((row) => ({ id: row.id, title: row.target, meta: `${reasonLabel[row.reason]} · ${row.createdOn}` }));
  const leads = data.leads
    .filter((row) => row.status === "new")
    .slice(0, PREVIEW)
    .map((row) => ({ id: row.id, title: row.name, meta: `Оставлен ${row.createdOn}` }));
  const requests = (data.requests ?? [])
    .filter((row) => row.status === "new")
    .slice(0, PREVIEW)
    .map((row) => ({ id: row.id, title: row.description, meta: `${row.category} · ${row.city} · ${row.createdOn}` }));
  const masters = (data.masters ?? [])
    .filter((row) => row.status === "pending")
    .slice(0, PREVIEW)
    .map((row) => ({ id: row.id, title: row.name || "Без имени", meta: [row.services.join(", "), row.city].filter(Boolean).join(" · ") }));
  const orders = data.orders.slice(0, RECENT_ORDERS);
  const metrics: Array<{ href: string; label: string; value: number }> = [
    { href: "/orders", label: "Заказов сегодня", value: stats.ordersToday },
  ];
  if (typeof data.totals?.orders === "number") {
    metrics.push({ href: "/orders", label: "Всего заказов", value: data.totals.orders });
  }
  if (typeof data.totals?.masters === "number") {
    metrics.push({ href: "/masters", label: "Анкет мастеров", value: data.totals.masters });
  }
  if (isAdmin && typeof data.totals?.users === "number") {
    metrics.push({ href: "/users", label: "Пользователей", value: data.totals.users });
  }
  const metricsGrid =
    metrics.length === 1
      ? "sm:max-w-xs"
      : metrics.length === 2
        ? "sm:grid-cols-2 xl:max-w-2xl"
        : metrics.length === 3
          ? "sm:grid-cols-3 xl:max-w-4xl"
          : "sm:grid-cols-2 xl:grid-cols-4";

  return (
    <>
      <PageHeader title="Обзор" hint="Что ждёт решения и текущие показатели сервиса." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
        <h2 className="mb-3 text-base font-semibold text-navy">Ждут решения</h2>
        <div className={`grid grid-cols-1 gap-4 ${isAdmin ? "md:grid-cols-2 2xl:grid-cols-4" : "md:grid-cols-2 xl:max-w-3xl"}`}>
          {isAdmin ? (
            <QueueCard href="/requests" title="Заявки клиентов" count={newRequestsCount(data)} rows={requests} empty="Новых заявок нет." />
          ) : null}
          <QueueCard href="/masters" title="Мастера" count={newMastersCount(data)} rows={masters} empty="Новых анкет нет." />
          <QueueCard href="/reports" title="Жалобы" count={stats.openReports} rows={reports} empty="Открытых жалоб нет." />
          {isAdmin ? (
            <QueueCard href="/leads" title="Лиды" count={newLeadsCount(data)} rows={leads} empty="Новых лидов нет." />
          ) : null}
        </div>

        <h2 className="mt-8 mb-3 text-base font-semibold text-navy">Показатели</h2>
        <div className={`grid grid-cols-1 gap-4 ${metricsGrid}`}>
          {metrics.map((metric) => (
            <Metric key={metric.label} href={metric.href} label={metric.label} value={metric.value} />
          ))}
        </div>

        <div className="mt-8 mb-3 flex items-center justify-between gap-3">
          <h2 className="text-base font-semibold text-navy">Последние заказы</h2>
          <Link href="/orders" className="text-sm font-semibold text-primary hover:underline">
            Все заказы
          </Link>
        </div>
        <div className="rounded-2xl bg-white ring-1 ring-line">
          {orders.length === 0 ? (
            <p className="px-4 py-6 text-sm text-muted">Заказов пока нет.</p>
          ) : (
            <ul className="divide-y divide-line">
              {orders.map((order) => (
                <li key={order.id} className="flex items-center justify-between gap-3 px-4 py-3">
                  <div className="min-w-0">
                    <p className="truncate text-sm font-medium text-navy">{order.title}</p>
                    <p className="truncate text-xs text-muted">
                      {[order.category, order.city, order.createdOn].filter(Boolean).join(" · ")}
                    </p>
                  </div>
                  <Badge tone={toneForOrder(order.status)}>{orderStatusLabel[order.status]}</Badge>
                </li>
              ))}
            </ul>
          )}
        </div>
      </DeskState>
    </>
  );
}
