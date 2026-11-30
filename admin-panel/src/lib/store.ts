"use client";

import { useSyncExternalStore } from "react";
import { createDemoData, setCategoryActive, setLeadStatus, setOrderStatus, setReportStatus, setUserStatus, decideKyc } from "./demo";
import type { AdminData } from "./types";

let data = createDemoData();
const listeners = new Set<() => void>();

function emit(next: AdminData) {
  data = next;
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

export const adminActions = {
  block(id: string) {
    emit(setUserStatus(data, id, "blocked"));
  },
  unblock(id: string) {
    emit(setUserStatus(data, id, "active"));
  },
  toggleCategory(id: string, active: boolean) {
    emit(setCategoryActive(data, id, active));
  },
  cancelOrder(id: string) {
    emit(setOrderStatus(data, id, "cancelled"));
  },
  approveKyc(id: string) {
    emit(decideKyc(data, id, "approved", null));
  },
  rejectKyc(id: string, reason: string) {
    emit(decideKyc(data, id, "rejected", reason.trim() || "Без комментария"));
  },
  resolveReport(id: string) {
    emit(setReportStatus(data, id, "resolved"));
  },
  dismissReport(id: string) {
    emit(setReportStatus(data, id, "dismissed"));
  },
  contactLead(id: string) {
    emit(setLeadStatus(data, id, "contacted"));
  },
};
