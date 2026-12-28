"use client";

import { useEffect, useState, type ReactNode } from "react";
import {
  actionTitle,
  adminActionCodes,
  adminActionLabels,
  adminTargetLabels,
  adminTargetTypes,
  targetTitle,
} from "@/lib/labels";
import {
  buildJournalQuery,
  emptyJournalFilters,
  fetchJournal,
  formatActionMeta,
  formatActionTime,
  type JournalFilters,
  type JournalResult,
} from "@/lib/journal";
import { notify, useAdminRole, useAdminStatus } from "@/lib/store";
import { Badge, Button, PageHeader, Panel, Table, Td, Th } from "./ui";

const CONTROL =
  "mt-1 w-full rounded-lg border border-line bg-white px-3 py-2.5 text-base text-navy transition-colors duration-150 focus:border-primary";

function FilterField({ label, children }: { label: string; children: ReactNode }) {
  return (
    <label className="block text-sm font-medium text-navy">
      {label}
      {children}
    </label>
  );
}

export function JournalView() {
  const role = useAdminRole();
  const deskStatus = useAdminStatus();
  // Роль известна только после загрузки обзора; до этого решение принимает бэкенд (403).
  const forbiddenByRole = deskStatus === "ready" && role !== "admin";

  const [filters, setFilters] = useState<JournalFilters>(emptyJournalFilters);
  const [page, setPage] = useState(1);
  const [reload, setReload] = useState(0);
  // Ответ хранится вместе с ключом запроса: «грузка» выводится из расхождения
  // ключей, а не из отдельного флага — так нельзя рассинхронизировать
  // индикатор с реальным запросом (и не нужен setState в теле эффекта,
  // который ругается правило react-hooks/set-state-in-effect).
  const [loaded, setLoaded] = useState<{ key: string; result: JournalResult } | null>(null);

  // Ключ — сам запрос: недописанный UUID или дата его не меняют и повторно не грузят.
  const query = buildJournalQuery(filters, page);
  const requestKey = `${query}|${reload}`;
  const result = loaded !== null && loaded.key === requestKey ? loaded.result : null;
  const loading = loaded === null || loaded.key !== requestKey;

  useEffect(() => {
    if (forbiddenByRole) return;
    const controller = new AbortController();
    void fetchJournal(query, controller.signal).then((next) => {
      if (controller.signal.aborted) return;
      setLoaded({ key: requestKey, result: next });
      if (next.status === "unauthorized") {
        window.location.replace("/login");
        return;
      }
      if (next.status === "forbidden") {
        notify({ text: "Журнал действий доступен только администраторам.", tone: "error" });
        return;
      }
      if (next.status === "error") {
        notify({ text: next.message, tone: "error" });
      }
    });
    return () => controller.abort();
  }, [query, forbiddenByRole, requestKey]);

  function updateFilter(next: Partial<JournalFilters>) {
    setFilters((current) => ({ ...current, ...next }));
    setPage(1);
  }

  function resetFilters() {
    setFilters(emptyJournalFilters);
    setPage(1);
  }

  if (forbiddenByRole || (result !== null && result.status === "forbidden")) {
    return (
      <>
        <PageHeader
          title="Журнал действий"
          hint="Кто и что менял в панели: блокировки, отмены, проверки мастеров."
        />
        <div role="alert" className="rounded-2xl bg-white px-4 py-8 text-center ring-1 ring-line">
          <p className="text-sm font-semibold text-navy">Нет доступа</p>
          <p className="mt-2 text-sm text-muted">Журнал действий доступен только администраторам.</p>
        </div>
      </>
    );
  }

  const rows = result !== null && result.status === "ok" ? result.page.rows : [];
  const currentPage = result !== null && result.status === "ok" ? result.page.currentPage : page;
  const lastPage = result !== null && result.status === "ok" ? result.page.lastPage : page;
  const errorMessage = result !== null && result.status === "error" ? result.message : "";
  const showSkeleton = loading && rows.length === 0 && errorMessage === "";

  return (
    <>
      <PageHeader
        title="Журнал действий"
        hint="Кто и что менял в панели: блокировки, отмены, проверки мастеров. Только чтение."
      />

      <div className="mb-4 grid gap-3 rounded-2xl bg-white p-4 ring-1 ring-line sm:grid-cols-2 xl:grid-cols-5">
        <FilterField label="Действие">
          <select
            className={CONTROL}
            value={filters.action}
            onChange={(event) => updateFilter({ action: event.target.value })}
          >
            <option value="">Все действия</option>
            {adminActionCodes.map((code) => (
              <option key={code} value={code}>
                {adminActionLabels[code]}
              </option>
            ))}
          </select>
        </FilterField>

        <FilterField label="Объект">
          <select
            className={CONTROL}
            value={filters.targetType}
            onChange={(event) => updateFilter({ targetType: event.target.value })}
          >
            <option value="">Все объекты</option>
            {adminTargetTypes.map((type) => (
              <option key={type} value={type}>
                {adminTargetLabels[type]}
              </option>
            ))}
          </select>
        </FilterField>

        <FilterField label="С даты">
          <input
            type="date"
            className={CONTROL}
            value={filters.from}
            onChange={(event) => updateFilter({ from: event.target.value })}
          />
        </FilterField>

        <FilterField label="По дату">
          <input
            type="date"
            className={CONTROL}
            value={filters.to}
            onChange={(event) => updateFilter({ to: event.target.value })}
          />
        </FilterField>

        <FilterField label="ID администратора">
          <input
            type="text"
            className={CONTROL}
            placeholder="UUID"
            value={filters.actorId}
            onChange={(event) => updateFilter({ actorId: event.target.value })}
          />
        </FilterField>

        <div className="flex items-end gap-2 sm:col-span-2 xl:col-span-5">
          <Button tone="ghost" onClick={resetFilters}>
            Сбросить фильтры
          </Button>
          <Button tone="ghost" disabled={loading} onClick={() => setReload((value) => value + 1)}>
            Обновить
          </Button>
        </div>
      </div>

      {errorMessage !== "" ? (
        <div role="alert" className="rounded-2xl bg-white px-4 py-8 text-center ring-1 ring-line">
          <p className="text-sm text-navy">{errorMessage}</p>
          <div className="mt-3 flex justify-center">
            <Button tone="ghost" onClick={() => setReload((value) => value + 1)}>
              Повторить
            </Button>
          </div>
        </div>
      ) : null}

      {showSkeleton ? (
        <p role="status" className="rounded-2xl bg-white px-4 py-8 text-center text-sm text-muted ring-1 ring-line">
          Загружаем данные…
        </p>
      ) : null}

      {errorMessage === "" && !showSkeleton ? (
        <>
          <Panel>
            <Table caption="Журнал действий администраторов" ariaLabel="Журнал действий администраторов">
              <thead>
                <tr>
                  <Th>Время</Th>
                  <Th>Администратор</Th>
                  <Th>Действие</Th>
                  <Th>Объект</Th>
                  <Th>Детали</Th>
                </tr>
              </thead>
              <tbody>
                {rows.length === 0 ? (
                  <tr>
                    <Td label="Результат" colSpan={5}>
                      Записей пока нет
                    </Td>
                  </tr>
                ) : null}
                {rows.map((row) => (
                  <tr key={row.id}>
                    <Td label="Время">
                      <span className="whitespace-nowrap">{formatActionTime(row.createdAt)}</span>
                    </Td>
                    <Td label="Администратор">{row.actorName || "—"}</Td>
                    <Td label="Действие">
                      <Badge tone="primary">{actionTitle(row.action)}</Badge>
                    </Td>
                    <Td label="Объект">
                      <span>{targetTitle(row.targetType)}</span>
                      {row.targetId ? (
                        <span className="ml-2 font-mono text-xs text-muted">{row.targetId}</span>
                      ) : null}
                    </Td>
                    <Td label="Детали">{formatActionMeta(row.meta)}</Td>
                  </tr>
                ))}
              </tbody>
            </Table>
          </Panel>

          <div className="mt-4 flex flex-wrap items-center justify-between gap-3">
            <p className="text-sm text-muted">
              Стр. {currentPage} из {lastPage}
              {loading ? <span className="ml-2">Обновляем…</span> : null}
            </p>
            <div className="flex gap-2">
              <Button
                tone="ghost"
                ariaLabel="Предыдущая страница"
                disabled={currentPage <= 1 || loading}
                onClick={() => setPage((value) => Math.max(1, value - 1))}
              >
                Назад
              </Button>
              <Button
                tone="ghost"
                ariaLabel="Следующая страница"
                disabled={currentPage >= lastPage || loading}
                onClick={() => setPage((value) => value + 1)}
              >
                Вперёд
              </Button>
            </div>
          </div>
        </>
      ) : null}
    </>
  );
}
