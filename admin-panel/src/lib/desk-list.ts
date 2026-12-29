import { useSearchParams } from "next/navigation";
import { useEffect, useState } from "react";
import { matchesQuery } from "./search";
import type { DeskListName } from "./types";

export const LIST_PER_PAGE = 50;
const SEARCH_DELAY_MS = 300;

interface Loaded<T> {
  key: string;
  /** Строки стола, при которых сделан запрос: сменились — ответ устарел. */
  source: T[];
  rows: T[];
  total: number;
  lastPage: number;
  failed: boolean;
}

export interface DeskList<T> {
  rows: T[];
  query: string;
  setQuery: (query: string) => void;
  /** Строка, ради которой пришли по ссылке `?q=…&id=…`. */
  linkedId: string | null;
  page: number;
  lastPage: number;
  setPage: (page: number) => void;
  loading: boolean;
  /** Показаны прежние найденные строки, новые ещё едут: действовать по ним рано. */
  refreshing: boolean;
  failed: boolean;
  retry: () => void;
}

/**
 * Список с поиском по всей базе. Первую страницу без запроса уже отдал стол
 * (`latest`), за остальным ходим на сервер. Пока ответа нет, показываем
 * совпадения среди загруженных строк.
 */
export function useDeskList<T>(
  resource: DeskListName,
  latest: T[],
  total: number | undefined,
  searchText: (row: T) => Array<string | null | undefined>,
): DeskList<T> {
  // Раздел рисуется только после проверки сессии, поэтому Suspense для сборки не нужен.
  const address = useSearchParams();
  const linkedQuery = address?.get("q") ?? "";
  const linkedId = address?.get("id") ?? null;
  const [query, setQueryState] = useState(linkedQuery);
  const [page, setPage] = useState(1);
  const [attempt, setAttempt] = useState(0);
  const [loaded, setLoaded] = useState<Loaded<T> | null>(null);

  // Пункт меню ведёт в тот же раздел без запроса: поиск из ссылки надо сбросить.
  const [lastLinkedQuery, setLastLinkedQuery] = useState(linkedQuery);
  if (linkedQuery !== lastLinkedQuery) {
    setLastLinkedQuery(linkedQuery);
    setQueryState(linkedQuery);
    setPage(1);
  }

  const term = query.trim();
  const remote = term !== "" || page > 1;
  const params = new URLSearchParams({ page: String(page) });
  if (term) params.set("q", term);
  const search = params.toString();
  const key = `${search}|${attempt}`;

  useEffect(() => {
    if (!remote) return;
    const controller = new AbortController();
    const timer = setTimeout(async () => {
      const next = await fetchPage<T>(`/api/desk/${resource}?${search}`, controller.signal);
      if (controller.signal.aborted) return;
      setLoaded({ key, source: latest, ...next });
    }, SEARCH_DELAY_MS);
    return () => {
      clearTimeout(timer);
      controller.abort();
    };
    // latest меняется после каждого действия: найденные строки тоже надо обновить.
  }, [remote, resource, search, key, latest]);

  const current = loaded !== null && loaded.key === key ? loaded : null;
  const setQuery = (next: string) => {
    setQueryState(next);
    setPage(1);
  };
  const retry = () => setAttempt((value) => value + 1);
  const base = { query, setQuery, linkedId, page, setPage, retry };

  if (!remote) {
    const lastPage = Math.max(1, Math.ceil((total ?? latest.length) / LIST_PER_PAGE));
    return { ...base, rows: latest, lastPage, loading: false, refreshing: false, failed: false };
  }
  if (current && !current.failed) {
    // Строк стало меньше, чем было страниц: кнопка «Назад» должна остаться.
    const lastPage = Math.max(page, current.lastPage);
    return { ...base, rows: current.rows, lastPage, loading: false, refreshing: current.source !== latest, failed: false };
  }
  return {
    ...base,
    rows: page === 1 ? latest.filter((row) => matchesQuery(searchText(row), term)) : [],
    lastPage: Math.max(page, loaded?.lastPage ?? page),
    loading: current === null,
    refreshing: false,
    failed: current !== null,
  };
}

async function fetchPage<T>(url: string, signal: AbortSignal): Promise<Omit<Loaded<T>, "key" | "source">> {
  const failure = { rows: [], total: 0, lastPage: 1, failed: true };
  try {
    const response = await fetch(url, { headers: { Accept: "application/json" }, cache: "no-store", signal });
    if (response.status === 401) {
      window.location.replace("/login");
      return failure;
    }
    if (!response.ok) return failure;
    const payload = (await response.json()) as { data?: T[]; meta?: { last_page?: number; total?: number } };
    if (!Array.isArray(payload.data)) return failure;
    return {
      rows: payload.data,
      total: payload.meta?.total ?? payload.data.length,
      lastPage: payload.meta?.last_page ?? 1,
      failed: false,
    };
  } catch {
    return failure;
  }
}
