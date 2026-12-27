"use client";

import { useDeskList } from "@/lib/desk-list";
import { invoiceStatusLabel } from "@/lib/labels";
import { loadDesk, useAdminData, useAdminStatus } from "@/lib/store";
import type { InvoiceRow } from "@/lib/types";
import { toneForInvoice } from "./view-tones";
import { Badge, DeskState, ListStatus, PageHeader, Pager, Panel, SearchBox, Table, Td, Th } from "./ui";

const searchText = (row: InvoiceRow) => [row.userName, row.provider];

export function InvoicesView() {
  const { invoices, totals } = useAdminData();
  const list = useDeskList("invoices", invoices, totals?.invoices, searchText);
  const rows = list.rows;
  const status = useAdminStatus();
  return (
    <>
      <PageHeader title="Счета" hint="Пополнения кошелька. Зачисление делает вебхук банка, вручную сумму не меняем." />
      <SearchBox label="Найти по мастеру, телефону или номеру платежа" value={list.query} onChange={list.setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <ListStatus loading={list.loading} failed={list.failed} onRetry={list.retry} />
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Мастер</Th>
              <Th>Провайдер</Th>
              <Th>Сумма</Th>
              <Th>Статус</Th>
              <Th>Оплачен</Th>
            </tr>
          </thead>
          <tbody>
            {rows.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={5}>{list.loading ? "Ищем…" : list.query ? "Ничего не нашли. Измените запрос." : "Счетов пока нет."}</Td>
              </tr>
            ) : null}
            {rows.map((row) => (
              <tr key={row.id}>
                <Td label="Мастер">{row.userName}</Td>
                <Td label="Провайдер">{row.provider}</Td>
                <Td label="Сумма">{row.amount} TJS</Td>
                <Td label="Статус"><Badge tone={toneForInvoice(row.status)}>{invoiceStatusLabel[row.status]}</Badge></Td>
                <Td label="Оплачен">{row.paidOn ?? "—"}</Td>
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
