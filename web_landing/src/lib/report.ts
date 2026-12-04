/**
 * Жалоба UGC-модерации (docs/api-contract.md, раздел «Reviews / Reports»).
 *
 * Жалобу может подать гость — авторизация не требуется (reporter_id в
 * бэкенде остаётся null). Контракт бэкенда:
 *   POST /api/v1/reports
 *   {reportable_type: user|order|review, reportable_id: uuid,
 *    reason: spam|fraud|abuse|other, comment?: ≤2000}
 *
 * Здесь — только типы и валидация, общая для формы (клиент) и
 * route handler (сервер): в бэкенд уходит только нормализованный объект.
 */

import { isUuid } from "./config";

export const REPORTABLE_TYPES = ["user", "order", "review"] as const;
export type ReportableType = (typeof REPORTABLE_TYPES)[number];

export const REPORT_REASONS = ["spam", "fraud", "abuse", "other"] as const;
export type ReportReason = (typeof REPORT_REASONS)[number];

/** Максимум комментария к жалобе (контракт бэкенда: max:2000). */
export const MAX_REPORT_COMMENT_LENGTH = 2000;

export interface ReportPayload {
  reportable_type: ReportableType;
  reportable_id: string;
  reason: ReportReason;
  comment?: string;
}

export const REPORTABLE_TYPE_LABELS: Record<ReportableType, string> = {
  user: "Анкета мастера",
  order: "Заказ",
  review: "Отзыв",
};

export const REPORT_REASON_LABELS: Record<ReportReason, string> = {
  spam: "Спам или навязчивая реклама",
  fraud: "Мошенничество",
  abuse: "Оскорбления, грубость",
  other: "Другое",
};

export function isReportableType(value: unknown): value is ReportableType {
  return typeof value === "string" && (REPORTABLE_TYPES as readonly string[]).includes(value);
}

export function isReportReason(value: unknown): value is ReportReason {
  return typeof value === "string" && (REPORT_REASONS as readonly string[]).includes(value);
}

/**
 * Принимает произвольный payload и возвращает нормализованную жалобу
 * (только разрешённые поля) либо null, если данные некорректны.
 */
export function reportFromPayload(payload: unknown): ReportPayload | null {
  if (typeof payload !== "object" || payload === null) return null;
  const p = payload as Record<string, unknown>;

  if (!isReportableType(p.reportable_type)) return null;
  if (!isReportReason(p.reason)) return null;
  if (typeof p.reportable_id !== "string") return null;

  const reportableId = p.reportable_id.trim();
  if (!isUuid(reportableId)) return null;

  if (p.comment !== undefined && p.comment !== null && typeof p.comment !== "string") {
    return null;
  }
  const comment = typeof p.comment === "string" ? p.comment.trim() : "";
  if (comment.length > MAX_REPORT_COMMENT_LENGTH) return null;

  return {
    reportable_type: p.reportable_type,
    reportable_id: reportableId,
    reason: p.reason,
    ...(comment ? { comment } : {}),
  };
}
