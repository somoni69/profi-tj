"use client";

import { useSyncExternalStore } from "react";
import type { AdminData, DeskStats } from "./types";

export type Notice = { text: string; tone: "success" | "error" };
export type DeskStatus = "loading" | "ready" | "error";
export interface DeskFreshness {
  /** Когда пришли показанные строки, мс. */
  loadedAt: number | null;
  refreshing: boolean;
  /** Последнее обновление не удалось, на экране прежние строки. */
  failed: boolean;
}

const emptyData: AdminData = {
  users: [],
  categories: [],
  orders: [],
  verifications: [],
  reports: [],
  leads: [],
};

const emptyStats: DeskStats = {
  ordersToday: 0,
  openReports: 0,
};

const emptyPending: ReadonlySet<string> = new Set();
const emptyFreshness: DeskFreshness = { loadedAt: null, refreshing: false, failed: false };
/** Моложе минуты строки сами не перезапрашиваем. */
const STALE_AFTER_MS = 60_000;

let data: AdminData = emptyData;
let stats: DeskStats = emptyStats;
let role: "admin" | "moderator" = "moderator";
let notice: Notice | null = null;
let status: DeskStatus = "loading";
let pending: ReadonlySet<string> = emptyPending;
let freshness: DeskFreshness = emptyFreshness;
/** Баннер о сбое загрузки: удачная загрузка снимает его, а сообщение о действии — нет. */
let loadNotice: Notice | null = null;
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

export function useDeskFreshness(): DeskFreshness {
  return useSyncExternalStore(subscribeAdmin, () => freshness, () => emptyFreshness);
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
  freshness = emptyFreshness;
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

/** Оператор вернулся на вкладку или сменил раздел: старые строки пора перезапросить. */
export function refreshStaleDesk(): void {
  // Действие в пути само перезагрузит стол после ответа.
  if (freshness.loadedAt === null || freshness.refreshing || pending.size > 0) return;
  if (Date.now() - freshness.loadedAt < STALE_AFTER_MS) return;
  void loadDesk();
}

/** Уже показанные строки не прячем: иначе пропадёт и набранная причина отказа. */
function failLoad(text: string) {
  freshness = { ...freshness, refreshing: false, failed: data !== emptyData };
  if (data === emptyData) {
    status = "error";
    loadNotice = { text, tone: "error" };
    setNotice(loadNotice);
  }
  emit();
}

async function runLoad(seq: number, request?: Promise<Response>): Promise<void> {
  // Строки не сбрасываем: повторная загрузка после действия не должна мигать пустой таблицей.
  if (data === emptyData) status = "loading";
  freshness = { ...freshness, refreshing: true };
  emit();

  let response: Response;
  try {
    response = await (request ?? fetchDesk());
  } catch {
    if (seq !== loadSeq) return latestLoad;
    failLoad("Сервер админки недоступен. Проверьте сеть.");
    return;
  }
  if (seq !== loadSeq) return latestLoad;

  if (response.status === 401) {
    window.location.replace("/login");
    return;
  }
  if (!response.ok) {
    // Доступ в панель сняли: прежние строки с телефонами на экране не оставляем.
    if (response.status === 403) clearRows();
    failLoad("Не удалось загрузить данные.");
    return;
  }

  const payload = (await response.json().catch(() => null)) as {
    data?: AdminData & { role: "admin" | "moderator"; stats: DeskStats };
  } | null;
  if (seq !== loadSeq) return latestLoad;
  if (!payload?.data) {
    // 200 с HTML от прокси не должен оставлять вечное «Загружаем данные…».
    failLoad("Сервер вернул непонятный ответ.");
    return;
  }
  const { role: nextRole, stats: nextStats, ...rows } = payload.data;
  data = rows;
  stats = nextStats;
  role = nextRole;
  status = "ready";
  freshness = { loadedAt: Date.now(), refreshing: false, failed: false };
  if (notice !== null && notice === loadNotice) setNotice(null);
  loadNotice = null;
  emit();
}

const UNKNOWN_OUTCOME = "Сервер не подтвердил действие. Возможно, изменение не сохранено: проверьте строку, прежде чем повторять.";

/** Причину отказа пишет бэкенд. Ответы 429 и 5xx приходят по-английски, их объясняем сами. */
function failureText(code: number, message?: string): string {
  if (code >= 500) return UNKNOWN_OUTCOME;
  if (code === 429) return "Слишком много запросов подряд. Изменение не сохранено, повторите через минуту.";
  return message || "Не получилось сохранить.";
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
      setNotice({ text: failureText(response.status, payload?.message), tone: "error" });
    } else {
      setNotice(success ? { text: success, tone: "success" } : null);
    }
    // И после отказа: строку мог уже обработать другой оператор.
    await loadDesk();
  } catch {
    // Запрос мог дойти до сервера, хотя ответ потерялся.
    setNotice({ text: UNKNOWN_OUTCOME, tone: "error" });
    await loadDesk();
  } finally {
    setPending(key, false);
    emit();
  }
}

export const adminActions = {
  // Имя передаёт таблица: найденной поиском строки в столе может не быть.
  block(id: string, name = "Пользователь") {
    void mutate(`users:${id}`, `/api/desk/users/${id}/block`, "POST", {}, `${name}: доступ закрыт.`);
  },
  unblock(id: string, name = "Пользователь") {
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
  cancelOrder(id: string, title = "Заказ") {
    void mutate(`orders:${id}`, `/api/desk/orders/${id}/cancel`, "POST", {}, `«${title}» отменён.`);
  },
  approveKyc(id: string, name = "Мастер") {
    void mutate(`verifications:${id}`, `/api/desk/verifications/${id}/approve`, "POST", {}, `${name}: «Проверено» возвращено.`);
  },
  rejectKyc(id: string, reason: string, name = "Мастер") {
    const trimmed = reason.trim();
    if (!trimmed) return;
    void mutate(
      `verifications:${id}`,
      `/api/desk/verifications/${id}/reject`,
      "POST",
      { reason: trimmed },
      `${name}: «Проверено» снято.`,
    );
  },
  resolveReport(id: string) {
    void mutate(`reports:${id}`, `/api/desk/reports/${id}/resolve`, "POST", {}, "Жалоба отмечена решённой.");
  },
  dismissReport(id: string) {
    void mutate(`reports:${id}`, `/api/desk/reports/${id}/dismiss`, "POST", {}, "Жалоба отклонена.");
  },
  hideReview(id: string) {
    void mutate(`reports:${id}`, `/api/desk/reports/${id}/hide-review`, "POST", {}, "Отзыв скрыт, рейтинг пересчитан.");
  },
  approveMaster(id: string, name = "Мастер") {
    void mutate(`masters:${id}`, `/api/desk/masters/${id}/approve`, "POST", {}, `${name}: анкета одобрена.`);
  },
  declineMaster(id: string, reason: string, name = "Мастер") {
    void mutate(`masters:${id}`, `/api/desk/masters/${id}/decline`, "POST", { reason }, `${name}: анкета скрыта от клиентов.`);
  },
  payPurchase(id: string, terms: { amount_tjs?: string; period_days?: number } = {}) {
    void mutate(`purchases:${id}`, `/api/desk/purchases/${id}/paid`, "POST", terms, "Оплата подтверждена, доступ открыт.");
  },
  rejectPurchase(id: string, reason: string) {
    void mutate(`purchases:${id}`, `/api/desk/purchases/${id}/reject`, "POST", { reason }, "Заявка на оплату отклонена.");
  },
  contactLead(id: string, name = "мастером") {
    void mutate(`leads:${id}`, `/api/desk/leads/${id}/contacted`, "POST", {}, `С ${name} связались.`);
  },
  contactRequest(id: string) {
    void mutate(`requests:${id}`, `/api/desk/requests/${id}/contacted`, "POST", {}, "Заявка отмечена: с клиентом связались.");
  },
};
