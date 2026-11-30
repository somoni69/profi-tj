"use client";

import { useSyncExternalStore } from "react";
import { createDemoData, setCategoryActive, setLeadStatus, setOrderStatus, setReportStatus, setUserStatus, decideKyc } from "./demo";
import type { AdminData } from "./types";

let data = createDemoData();
let notice = "";
const listeners = new Set<() => void>();

function emit(next: AdminData, message?: string) {
  data = next;
  if (message) notice = message;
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

export function useAdminNotice(): string {
  return useSyncExternalStore(subscribeAdmin, () => notice, () => "");
}

export const adminActions = {
  block(id: string) {
    const name = data.users.find((user) => user.id === id)?.name ?? "Пользователь";
    emit(setUserStatus(data, id, "blocked"), `${name}: доступ к API закрыт.`);
  },
  unblock(id: string) {
    const name = data.users.find((user) => user.id === id)?.name ?? "Пользователь";
    emit(setUserStatus(data, id, "active"), `${name}: доступ восстановлен.`);
  },
  toggleCategory(id: string, active: boolean) {
    const name = data.categories.find((row) => row.id === id)?.nameRu ?? "Категория";
    emit(setCategoryActive(data, id, active), active ? `${name} снова в каталоге.` : `${name} скрыта из каталога.`);
  },
  cancelOrder(id: string) {
    const title = data.orders.find((row) => row.id === id)?.title ?? "Заказ";
    const next = setOrderStatus(data, id, "cancelled");
    if (next === data || next.orders.find((row) => row.id === id)?.status !== "cancelled") return;
    emit(next, `«${title}» отменён. В боевой админке здесь же вернутся деньги за отклики.`);
  },
  approveKyc(id: string) {
    const name = data.verifications.find((row) => row.id === id)?.userName ?? "Мастер";
    const next = decideKyc(data, id, "approved", null);
    if (next === data) return;
    emit(next, `${name}: паспорт проверен.`);
  },
  rejectKyc(id: string, reason: string) {
    const trimmed = reason.trim();
    if (!trimmed) return;
    const name = data.verifications.find((row) => row.id === id)?.userName ?? "Мастер";
    const next = decideKyc(data, id, "rejected", trimmed);
    if (next === data) return;
    emit(next, `${name}: проверка отклонена. Причина сохранена.`);
  },
  resolveReport(id: string) {
    const next = setReportStatus(data, id, "resolved");
    emit(next, "Жалоба отмечена решённой.");
  },
  dismissReport(id: string) {
    const next = setReportStatus(data, id, "dismissed");
    emit(next, "Жалоба отклонена.");
  },
  contactLead(id: string) {
    const name = data.leads.find((row) => row.id === id)?.name ?? "Мастер";
    const next = setLeadStatus(data, id, "contacted");
    if (next.leads.find((row) => row.id === id)?.status !== "contacted") return;
    emit(next, `С ${name} связались.`);
  },
};
