"use client";

import { useDeskList } from "@/lib/desk-list";
import { ledgerTypeLabel } from "@/lib/labels";
import { loadDesk, useAdminData, useAdminStatus } from "@/lib/store";
import type { LedgerRow } from "@/lib/types";
import { DeskState, ListStatus, PageHeader, Pager, Panel, SearchBox, Table, Td, Th } from "./ui";

const searchText = (row: LedgerRow) => [row.userName, row.description];

export function LedgerView() {
  const { ledger, totals } = useAdminData();
  const list = useDeskList("ledger", ledger, totals?.ledger, searchText);
  const rows = list.rows;
  const status = useAdminStatus();
  return (
    <>
      <PageHeader title="Журнал кошелька" hint="Только чтение. Баланс меняется строками ledger, править сумму здесь нельзя." />
      <SearchBox label="Найти по мастеру, телефону или описанию" value={list.query} onChange={list.setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <ListStatus loading={list.loading} failed={list.failed} onRetry={list.retry} />
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Дата</Th>
              <Th>Мастер</Th>
              <Th>Тип</Th>
              <Th>Сумма</Th>
              <Th>Баланс</Th>
              <Th>После</Th>
              <Th>Описание</Th>
            </tr>
          </thead>
          <tbody>
            {rows.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={7}>{list.loading ? "Ищем…" : list.query ? "Ничего не нашли. Измените запрос." : "Движений по кошельку пока нет."}</Td>
              </tr>
            ) : null}
            {rows.map((row) => (
              <tr key={row.id}>
                <Td label="Дата">{row.createdOn}</Td>
                <Td label="Мастер">{row.userName}</Td>
                <Td label="Тип">{ledgerTypeLabel[row.type]}</Td>
                <Td label="Сумма">{row.amount}</Td>
                <Td label="Баланс">{row.balanceType === "bonus" ? "Бонус" : "Основной"}</Td>
                <Td label="После">{row.balanceAfter}</Td>
                <Td label="Описание">{row.description}</Td>
              </tr>
            ))}
          </tbody>
        </Table>
      </Panel>
      <Pager page={list.page} lastPage={list.lastPage} loading={list.loading} onPage={list.setPage} />
      </DeskState>
    </>
  );
}
