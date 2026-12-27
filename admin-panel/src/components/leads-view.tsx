"use client";

import { useDeskList } from "@/lib/desk-list";
import { leadStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import type { LeadRow } from "@/lib/types";
import { Badge, Button, DeskState, ListStatus, PageHeader, Pager, Panel, SearchBox, Table, Td, Th } from "./ui";

const searchText = (row: LeadRow) => [row.name, row.phone, row.city, row.category];

export function LeadsView() {
  const { leads, totals } = useAdminData();
  const list = useDeskList("leads", leads, totals?.leads, searchText);
  const rows = list.rows;
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  return (
    <>
      <PageHeader title="Лиды с лендинга" hint="Заявки «стать усто» до запуска приложения. Новую можно отметить как «связались»." />
      <SearchBox label="Найти по имени, телефону, городу или категории" value={list.query} onChange={list.setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <ListStatus loading={list.loading} failed={list.failed} onRetry={list.retry} />
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Имя</Th>
              <Th>Телефон</Th>
              <Th>Город</Th>
              <Th>Категория</Th>
              <Th>Подана</Th>
              <Th>Статус</Th>
              <Th>Действие</Th>
            </tr>
          </thead>
          <tbody>
            {rows.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={7}>{list.loading ? "Ищем…" : list.query ? "Ничего не нашли. Измените запрос." : "Заявок пока нет."}</Td>
              </tr>
            ) : null}
            {rows.map((row) => (
              <tr key={row.id}>
                <Td label="Имя">{row.name}</Td>
                <Td label="Телефон">{row.phone}</Td>
                <Td label="Город">{row.city}</Td>
                <Td label="Категория">{row.category}</Td>
                <Td label="Подана">{row.createdOn}</Td>
                <Td label="Статус"><Badge tone={row.status === "new" ? "warning" : "success"}>{leadStatusLabel[row.status]}</Badge></Td>
                <Td label="Действие">
                  {canWrite && row.status === "new" ? (
                    <Button disabled={pending.has(`leads:${row.id}`)} onClick={() => adminActions.contactLead(row.id)}>Связались</Button>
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
