"use client";

import { useSyncExternalStore } from "react";
import type { AdminData, DeskStats } from "./types";

export type Notice = { text: string; tone: "success" | "error" };
export type DeskStatus = "loading" | "ready" | "error";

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

const emptyPending: ReadonlySet<string> = new Set();

let data: AdminData = emptyData;
let stats: DeskStats = emptyStats;
let role: "admin" | "moderator" = "moderator";
let notice: Notice | null = null;
let status: DeskStatus = "loading";
let pending: ReadonlySet<string> = emptyPending;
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

export function useAdminNotice(): Notice | null {
  return useSyncExternalStore(subscribeAdmin, () => notice, () => null);
}

export function useAdminStatus(): DeskStatus {
  return useSyncExternalStore(subscribeAdmin, () => status, () => "loading");
}

export function useAdminPending(): ReadonlySet<string> {
  return useSyncExternalStore(subscribeAdmin, () => pending, () => emptyPending);
}

export function dismissNotice(): void {
  if (!notice) return;
  notice = null;
  emit();
}

/** Внешние разделы (журнал действий) сообщают об ошибках через общий баннер панели. */
export function notify(next: Notice | null): void {
  setNotice(next);
  emit();
}

function setNotice(next: Notice | null) {
  notice = next;
}

function setPending(id: string, busy: boolean) {
  const next = new Set(pending);
  if (busy) next.add(id);
  else next.delete(id);
  pending = next;
}

function clearRows() {
  data = emptyData;
  stats = emptyStats;
  role = "moderator";
}

export function resetDesk(): void {
  // Ответ, отправленный до выхода, не должен вернуть строки в очищенный стор.
  loadSeq += 1;
  latestLoad = Promise.resolve();
  clearRows();
  notice = null;
  status = "loading";
  pending = emptyPending;
  emit();
}

let loadSeq = 0;
let latestLoad: Promise<void> = Promise.resolve();

export function fetchDesk(): Promise<Response> {
  return fetch("/api/desk", { headers: { Accept: "application/json" } });
}

/**
 * Применяется только ответ на самый свежий запрос: после двух действий подряд
 * старый ответ не должен перетереть новые строки.
 * `request` — уже отправленный fetchDesk(), чтобы не ждать проверки сессии.
 */
export function loadDesk(request?: Promise<Response>): Promise<void> {
  loadSeq += 1;
  latestLoad = runLoad(loadSeq, request);
  return latestLoad;
}

async function runLoad(seq: number, request?: Promise<Response>): Promise<void> {
  // Строки не сбрасываем: повторная загрузка после действия не должна мигать пустой таблицей.
  if (data === emptyData) status = "loading";
  emit();

  let response: Response;
  try {
    response = await (request ?? fetchDesk());
  } catch {
    if (seq !== loadSeq) return latestLoad;
    status = "error";
    setNotice({ text: "Сервер админки недоступен. Проверьте сеть.", tone: "error" });
    emit();
    return;
  }
  if (seq !== loadSeq) return latestLoad;

  if (response.status === 401) {
    window.location.replace("/login");
    return;
  }
  if (!response.ok) {
    status = "error";
    setNotice({ text: "Не удалось загрузить данные.", tone: "error" });
    emit();
    return;
  }

  const payload = (await response.json().catch(() => null)) as {
    data?: AdminData & { role: "admin" | "moderator"; stats: DeskStats };
  } | null;
  if (seq !== loadSeq) return latestLoad;
  if (!payload?.data) {
    // 200 с HTML от прокси не должен оставлять вечное «Загружаем данные…».
    status = "error";
    setNotice({ text: "Сервер вернул непонятный ответ.", tone: "error" });
    emit();
    return;
  }
  const { role: nextRole, stats: nextStats, ...rows } = payload.data;
  data = rows;
  stats = nextStats;
  role = nextRole;
  status = "ready";
  emit();
}

async function mutate(
  key: string,
  path: string,
  method: "POST" | "PATCH",
  body?: unknown,
  success?: string,
): Promise<void> {
  if (pending.has(key)) return;
  setPending(key, true);
  emit();

  try {
    const response = await fetch(path, {
      method,
      headers: { Accept: "application/json", "Content-Type": "application/json" },
      body: body === undefined ? undefined : JSON.stringify(body),
    });

    if (response.status === 401) {
      window.location.replace("/login");
      return;
    }

    if (!response.ok) {
      const payload = (await response.json().catch(() => null)) as { message?: string } | null;
      setNotice({ text: payload?.message || "Не получилось сохранить.", tone: "error" });
      emit();
      return;
    }

    setNotice(success ? { text: success, tone: "success" } : null);
    await loadDesk();
  } catch {
    setNotice({ text: "Сервер админки недоступен. Изменение не сохранено.", tone: "error" });
    emit();
  } finally {
    setPending(key, false);
    emit();
  }
}

export const adminActions = {
  block(id: string) {
    const name = data.users.find((user) => user.id === id)?.name ?? "Пользователь";
    void mutate(`users:${id}`, `/api/desk/users/${id}/block`, "POST", {}, `${name}: доступ закрыт.`);
  },
  unblock(id: string) {
    const name = data.users.find((user) => user.id === id)?.name ?? "Пользователь";
    void mutate(`users:${id}`, `/api/desk/users/${id}/unblock`, "POST", {}, `${name}: доступ восстановлен.`);
  },
  toggleCategory(id: string, active: boolean) {
    const name = data.categories.find((row) => row.id === id)?.nameRu ?? "Категория";
    void mutate(
      `categories:${id}`,
      `/api/desk/categories/${id}`,
      "PATCH",
      { active },
      active ? `${name} снова в каталоге.` : `${name} скрыта из каталога.`,
    );
  },
  cancelOrder(id: string) {
    const title = data.orders.find((row) => row.id === id)?.title ?? "Заказ";
    void mutate(`orders:${id}`, `/api/desk/orders/${id}/cancel`, "POST", {}, `«${title}» отменён.`);
  },
  approveKyc(id: string) {
    const name = data.verifications.find((row) => row.id === id)?.userName ?? "Мастер";
    void mutate(`verifications:${id}`, `/api/desk/verifications/${id}/approve`, "POST", {}, `${name}: паспорт проверен.`);
  },
  rejectKyc(id: string, reason: string) {
    const trimmed = reason.trim();
    if (!trimmed) return;
    const name = data.verifications.find((row) => row.id === id)?.userName ?? "Мастер";
    void mutate(
      `verifications:${id}`,
      `/api/desk/verifications/${id}/reject`,
      "POST",
      { reason: trimmed },
      `${name}: проверка отклонена.`,
    );
  },
  resolveReport(id: string) {
    void mutate(`reports:${id}`, `/api/desk/reports/${id}/resolve`, "POST", {}, "Жалоба отмечена решённой.");
  },
  dismissReport(id: string) {
    void mutate(`reports:${id}`, `/api/desk/reports/${id}/dismiss`, "POST", {}, "Жалоба отклонена.");
  },
  contactLead(id: string) {
    const name = data.leads.find((row) => row.id === id)?.name ?? "Мастер";
    void mutate(`leads:${id}`, `/api/desk/leads/${id}/contacted`, "POST", {}, `С ${name} связались.`);
  },
  contactRequest(id: string) {
    void mutate(`requests:${id}`, `/api/desk/requests/${id}/contacted`, "POST", {}, "Заявка отмечена: с клиентом связались.");
  },
};
