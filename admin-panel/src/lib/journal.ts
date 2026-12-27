import { metaKeyLabel, metaValueLabel } from "./labels";
import type { AdminActionCode, AdminActionRow, AdminActionTargetType } from "./types";

/** Размер страницы зафиксирован контрактом эндпоинта GET /api/v1/admin/actions. */
export const JOURNAL_PER_PAGE = 20;

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const ACTION_PATTERN = /^[a-z][a-z0-9_]*\.[a-z][a-z0-9_]*$/;
const TARGET_PATTERN = /^[a-z][a-z0-9_]*$/;
// Год с ведущим нулём — это ещё не дописанное поле даты (0002, 0020, 0202).
const DATE_PATTERN = /^[1-9]\d{3}-\d{2}-\d{2}$/;
const ISO_PARTS = /^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})/;

export interface JournalFilters {
  action: string;
  targetType: string;
  actorId: string;
  from: string;
  to: string;
}

export const emptyJournalFilters: JournalFilters = {
  action: "",
  targetType: "",
  actorId: "",
  from: "",
  to: "",
};

export interface JournalPage {
  rows: AdminActionRow[];
  currentPage: number;
  lastPage: number;
  perPage: number;
  total: number;
}

export type JournalResult =
  | { status: "ok"; page: JournalPage }
  | { status: "forbidden" }
  | { status: "unauthorized" }
  | { status: "error"; message: string };

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

/** Берёт первое непустое значение из набора ключей: контракт snake_case, но панель привыкла к camelCase. */
function pick(source: Record<string, unknown>, ...keys: string[]): unknown {
  for (const key of keys) {
    const value = source[key];
    if (value !== undefined && value !== null) return value;
  }
  return undefined;
}

function text(value: unknown): string {
  if (typeof value === "string") return value.trim();
  if (typeof value === "number" && Number.isFinite(value)) return String(value);
  return "";
}

function positiveInt(value: unknown, fallback: number): number {
  const parsed = typeof value === "number" ? value : Number(value);
  if (!Number.isFinite(parsed)) return fallback;
  const rounded = Math.trunc(parsed);
  return rounded > 0 ? rounded : fallback;
}

/**
 * Собирает query для бэкенда: в мусорные параметры не попадаем,
 * значения кодируются — строка не может выбрать другой путь или метод.
 */
export function buildJournalQuery(filters: JournalFilters, page: number): string {
  const params = new URLSearchParams();

  const action = filters.action.trim();
  if (ACTION_PATTERN.test(action)) params.set("action", action);

  const targetType = filters.targetType.trim();
  if (TARGET_PATTERN.test(targetType)) params.set("target_type", targetType);

  const actorId = filters.actorId.trim();
  if (UUID_PATTERN.test(actorId)) params.set("actor_id", actorId);

  const from = filters.from.trim();
  if (DATE_PATTERN.test(from)) params.set("from", from);

  const to = filters.to.trim();
  if (DATE_PATTERN.test(to)) params.set("to", to);

  params.set("page", String(positiveInt(page, 1)));
  return params.toString();
}

export function normalizeActionRow(raw: unknown): AdminActionRow | null {
  if (!isRecord(raw)) return null;
  const id = text(pick(raw, "id"));
  if (!id) return null;

  const meta = pick(raw, "meta");
  // Неизвестные коды приводим к строке: подпись не найдётся — покажем сам код.
  return {
    id,
    actorId: text(pick(raw, "actor_id", "actorId")),
    actorName: text(pick(raw, "actor_name", "actorName")),
    action: (text(pick(raw, "action")) || "unknown") as AdminActionCode,
    targetType: (text(pick(raw, "target_type", "targetType")) || "unknown") as AdminActionTargetType,
    targetId: text(pick(raw, "target_id", "targetId")) || null,
    meta: isRecord(meta) ? meta : null,
    createdAt: text(pick(raw, "created_at", "createdAt")),
  };
}

function extractRows(data: unknown): unknown[] {
  if (Array.isArray(data)) return data;
  if (isRecord(data)) {
    if (Array.isArray(data.data)) return data.data;
    if (Array.isArray(data.rows)) return data.rows;
  }
  return [];
}

export function normalizeJournalPayload(payload: unknown): JournalPage {
  const root = isRecord(payload) ? payload : {};
  const rows = extractRows(root.data)
    .map(normalizeActionRow)
    .filter((row): row is AdminActionRow => row !== null);

  const meta = isRecord(root.meta) ? root.meta : {};
  const currentPage = positiveInt(pick(meta, "current_page", "currentPage"), 1);
  const lastPage = Math.max(currentPage, positiveInt(pick(meta, "last_page", "lastPage"), currentPage));
  const perPage = positiveInt(pick(meta, "per_page", "perPage"), JOURNAL_PER_PAGE);
  const total = positiveInt(pick(meta, "total", "total_count", "totalCount"), rows.length);

  return { rows, currentPage, lastPage, perPage, total };
}

/** Время показываем в том виде, в каком его отдал сервер: без молчаливой смены часового пояса. */
export function formatActionTime(value: string): string {
  const trimmed = value.trim();
  const match = ISO_PARTS.exec(trimmed);
  if (!match) return trimmed || "—";
  const [, year, month, day, hour, minute] = match;
  return `${day}.${month}.${year}, ${hour}:${minute}`;
}

function formatMetaValue(value: unknown): string {
  if (value === null || value === undefined) return "";
  if (typeof value === "string") return value.trim();
  if (typeof value === "boolean") return value ? "да" : "нет";
  if (typeof value === "number") return Number.isFinite(value) ? String(value) : "";
  if (Array.isArray(value)) return value.map(formatMetaValue).filter(Boolean).join(", ");
  if (isRecord(value)) {
    const json = JSON.stringify(value);
    return json === "{}" ? "" : json;
  }
  return "";
}

/** Детали — компактной строкой «ключ: значение». Пустые значения не выводим вовсе. */
export function formatActionMeta(meta: Record<string, unknown> | null): string {
  if (!meta) return "—";
  const parts: string[] = [];
  for (const [key, value] of Object.entries(meta)) {
    const formatted = formatMetaValue(value);
    if (!formatted) continue;
    parts.push(`${metaKeyLabel(key)}: ${metaValueLabel(formatted)}`);
  }
  return parts.length > 0 ? parts.join("; ") : "—";
}

/** `query` — результат buildJournalQuery(). */
export async function fetchJournal(query: string, signal?: AbortSignal): Promise<JournalResult> {
  let response: Response;
  try {
    response = await fetch(`/api/journal?${query}`, {
      headers: { Accept: "application/json" },
      cache: "no-store",
      signal,
    });
  } catch {
    return { status: "error", message: "Сервер админки недоступен. Проверьте сеть." };
  }

  if (response.status === 401) return { status: "unauthorized" };
  if (response.status === 403) return { status: "forbidden" };

  if (!response.ok) {
    const payload: unknown = await response.json().catch(() => null);
    const message =
      isRecord(payload) && typeof payload.message === "string"
        ? payload.message
        : "Не удалось загрузить журнал действий.";
    return { status: "error", message };
  }

  const payload: unknown = await response.json().catch(() => null);
  return { status: "ok", page: normalizeJournalPayload(payload) };
}
