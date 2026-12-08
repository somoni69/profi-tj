"use client";

import { useSyncExternalStore } from "react";
import type { AdminData, DeskStats } from "./types";

const emptyData: AdminData = {
  users: [],
  categories: [],
  orders: [],
  verifications: [],
  reports: [],
  leads: [],
  invoices: [],
  ledger: [],
};

const emptyStats: DeskStats = {
  pendingKyc: 0,
  ordersToday: 0,
  topupsToday: "0.00",
  openReports: 0,
};

let data: AdminData = emptyData;
let stats: DeskStats = emptyStats;
let role: "admin" | "moderator" = "moderator";
let notice = "";
const listeners = new Set<() => void>();

function emit() {
  listeners.forEach((listener) => listener());
}

export function getAdminData(): AdminData {
  return data;
}

export function subscribeAdmin(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

export function useAdminData(): AdminData {
  return useSyncExternalStore(subscribeAdmin, getAdminData, getAdminData);
}

export function useAdminStats(): DeskStats {
  return useSyncExternalStore(subscribeAdmin, () => stats, () => emptyStats);
}

export function useAdminRole(): "admin" | "moderator" {
  return useSyncExternalStore(subscribeAdmin, () => role, () => "moderator");
}

export function useAdminNotice(): string {
  return useSyncExternalStore(subscribeAdmin, () => notice, () => "");
}

function clearRows() {
  data = emptyData;
  stats = emptyStats;
  role = "moderator";
}

export function resetDesk(): void {
  clearRows();
  notice = "";
  emit();
}

export async function loadDesk(): Promise<void> {
  clearRows();
  emit();
  const response = await fetch("/api/desk", { headers: { Accept: "application/json" } });
  if (response.status === 401) {
    window.location.href = "/login";
    return;
  }
  if (!response.ok) {
    notice = "Не удалось загрузить данные.";
    emit();
    return;
  }

  const payload = (await response.json()) as { data: AdminData & { role: "admin" | "moderator"; stats: DeskStats } };
  const { role: nextRole, stats: nextStats, ...rows } = payload.data;
  data = rows;
  stats = nextStats;
  role = nextRole;
  emit();
}

async function mutate(path: string, method: "POST" | "PATCH", body?: unknown, success?: string): Promise<void> {
  const response = await fetch(path, {
    method,
    headers: { Accept: "application/json", "Content-Type": "application/json" },
    body: body === undefined ? undefined : JSON.stringify(body),
  });

  if (response.status === 401) {
    window.location.href = "/login";
    return;
  }

  if (!response.ok) {
    const payload = (await response.json().catch(() => null)) as { message?: string } | null;
    notice = payload?.message || "Не получилось сохранить.";
    emit();
    return;
  }

  if (success) notice = success;
  await loadDesk();
}

export const adminActions = {
  block(id: string) {
    const name = data.users.find((user) => user.id === id)?.name ?? "Пользователь";
    void mutate(`/api/desk/users/${id}/block`, "POST", {}, `${name}: доступ закрыт.`);
  },
  unblock(id: string) {
    const name = data.users.find((user) => user.id === id)?.name ?? "Пользователь";
    void mutate(`/api/desk/users/${id}/unblock`, "POST", {}, `${name}: доступ восстановлен.`);
  },
  toggleCategory(id: string, active: boolean) {
    const name = data.categories.find((row) => row.id === id)?.nameRu ?? "Категория";
    void mutate(
      `/api/desk/categories/${id}`,
      "PATCH",
      { active },
      active ? `${name} снова в каталоге.` : `${name} скрыта из каталога.`,
    );
  },
  cancelOrder(id: string) {
    const title = data.orders.find((row) => row.id === id)?.title ?? "Заказ";
    void mutate(`/api/desk/orders/${id}/cancel`, "POST", {}, `«${title}» отменён.`);
  },
  approveKyc(id: string) {
    const name = data.verifications.find((row) => row.id === id)?.userName ?? "Мастер";
    void mutate(`/api/desk/verifications/${id}/approve`, "POST", {}, `${name}: паспорт проверен.`);
  },
  rejectKyc(id: string, reason: string) {
    const trimmed = reason.trim();
    if (!trimmed) return;
    const name = data.verifications.find((row) => row.id === id)?.userName ?? "Мастер";
    void mutate(`/api/desk/verifications/${id}/reject`, "POST", { reason: trimmed }, `${name}: проверка отклонена.`);
  },
  resolveReport(id: string) {
    void mutate(`/api/desk/reports/${id}/resolve`, "POST", {}, "Жалоба отмечена решённой.");
  },
  dismissReport(id: string) {
    void mutate(`/api/desk/reports/${id}/dismiss`, "POST", {}, "Жалоба отклонена.");
  },
  contactLead(id: string) {
    const name = data.leads.find((row) => row.id === id)?.name ?? "Мастер";
    void mutate(`/api/desk/leads/${id}/contacted`, "POST", {}, `С ${name} связались.`);
  },
};
