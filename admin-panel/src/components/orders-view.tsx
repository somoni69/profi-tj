"use client";

import { useDeskList } from "@/lib/desk-list";
import { orderStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import { toneForOrder } from "./view-tones";
import type { OrderRow } from "@/lib/types";
import { Badge, Button, DeskState, emptyListText, LinkedMark, ListStatus, PageHeader, Pager, Panel, SearchBox, Table, Td, Th } from "./ui";

const searchText = (row: OrderRow) => [row.title, row.clientName, row.city, row.category];

export function OrdersView() {
  const { orders, totals } = useAdminData();
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  const list = useDeskList("orders", orders, totals?.orders, searchText);
  const rows = list.rows;
  return (
    <>
      <PageHeader title="Заказы" hint="Отмена не возвращает мастерам потраченные отклики. Телефон и адрес клиента здесь не показываются." />
      <SearchBox label="Найти заказ, клиента или город" value={list.query} onChange={list.setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <ListStatus list={list} />
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Заказ</Th>
              <Th>Клиент</Th>
              <Th>Категория</Th>
              <Th>Город</Th>
              <Th>Создан</Th>
              <Th>Бюджет</Th>
              <Th>Статус</Th>
              <Th>Действие</Th>
            </tr>
          </thead>
          <tbody>
            {rows.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={8}>{emptyListText(list, "Заказов пока нет.")}</Td>
              </tr>
            ) : null}
            {rows.map((row) => (
              <tr key={row.id}>
                <Td label="Заказ">
                  {row.title}
                  <LinkedMark list={list} id={row.id} />
                </Td>
                <Td label="Клиент">{row.clientName}</Td>
                <Td label="Категория">{row.category}</Td>
                <Td label="Город">{row.city}</Td>
                <Td label="Создан">{row.createdOn}</Td>
                <Td label="Бюджет">{row.budget ?? "Договорная"}</Td>
                <Td label="Статус"><Badge tone={toneForOrder(row.status)}>{orderStatusLabel[row.status]}</Badge></Td>
                <Td label="Действие">
                  {canWrite && (row.status === "published" || row.status === "in_progress") ? (
                    <Button tone="danger" disabled={list.refreshing || pending.has(`orders:${row.id}`)} onClick={() => { if (window.confirm(`Отменить заказ «${row.title}», клиент ${row.clientName || "без имени"}? Вернуть его будет нельзя.`)) adminActions.cancelOrder(row.id, row.title); }}>Отменить</Button>
                  ) : (
                    <span className="text-muted">—</span>
                  )}
                </Td>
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
