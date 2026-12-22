"use client";

import { useState } from "react";
import { matchesQuery } from "@/lib/search";
import { orderStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import { toneForOrder } from "./view-tones";
import { Badge, Button, DeskState, PageHeader, Panel, SearchBox, Table, Td, Th, TruncationNotice } from "./ui";
export function OrdersView() {
  const { orders, totals } = useAdminData();
  const truncated = (totals?.orders ?? 0) > orders.length;
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  const [query, setQuery] = useState("");
  const rows = orders.filter((row) => matchesQuery([row.title, row.clientName, row.city, row.category], query));
  return (
    <>
      <PageHeader title="Заказы" hint="Отмена идёт через сервис заказов и возвращает деньги за отклики. Телефон и адрес клиента здесь не показываются." />
      <SearchBox label="Найти заказ, клиента или город" value={query} onChange={setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <TruncationNotice shown={orders.length} total={totals?.orders} />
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
                <Td label="Результат" colSpan={8}>{truncated ? "В показанных строках не нашли. Измените запрос." : "Заказов не нашли. Измените запрос."}</Td>
              </tr>
            ) : null}
            {rows.map((row) => (
              <tr key={row.id}>
                <Td label="Заказ">{row.title}</Td>
                <Td label="Клиент">{row.clientName}</Td>
                <Td label="Категория">{row.category}</Td>
                <Td label="Город">{row.city}</Td>
                <Td label="Создан">{row.createdOn}</Td>
                <Td label="Бюджет">{row.budget ?? "Договорная"}</Td>
                <Td label="Статус"><Badge tone={toneForOrder(row.status)}>{orderStatusLabel[row.status]}</Badge></Td>
                <Td label="Действие">
                  {canWrite && (row.status === "published" || row.status === "in_progress") ? (
                    <Button tone="danger" disabled={pending.has(`orders:${row.id}`)} onClick={() => { if (window.confirm(`Отменить заказ «${row.title}»? Вернуть его будет нельзя.`)) adminActions.cancelOrder(row.id); }}>Отменить</Button>
                  ) : (
                    <span className="text-muted">—</span>
                  )}
                </Td>
              </tr>
            ))}
          </tbody>
        </Table>
      </Panel>
      </DeskState>
    </>
  );
}
