"use client";

import { useDeskList } from "@/lib/desk-list";
import { leadStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import type { ClientRequestRow } from "@/lib/types";
import { Badge, Button, DeskState, emptyListText, ListStatus, PageHeader, Pager, Panel, PhoneLink, SearchBox, Table, Td, Th } from "./ui";

// Одна и та же ссылка: новый массив на каждый рендер перезапускал бы поиск.
const NO_REQUESTS: ClientRequestRow[] = [];
const searchText = (row: ClientRequestRow) => [row.description, row.phone, row.city, row.category];

export function RequestsView() {
  const { requests = NO_REQUESTS, totals } = useAdminData();
  const list = useDeskList("requests", requests, totals?.requests, searchText);
  const rows = list.rows;
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  return (
    <>
      <PageHeader title="Заявки клиентов" hint="Людям с сайта нужен мастер. Позвоните и отметьте заявку как «связались»." />
      <SearchBox label="Найти по описанию, телефону, городу или услуге" value={list.query} onChange={list.setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
        <ListStatus list={list} />
        <Panel>
          <Table>
            <thead>
              <tr>
                <Th>Что случилось</Th>
                <Th>Телефон</Th>
                <Th>Услуга</Th>
                <Th>Город</Th>
                <Th>Подана</Th>
                <Th>Статус</Th>
                <Th>Действие</Th>
              </tr>
            </thead>
            <tbody>
              {rows.length === 0 ? (
                <tr>
                  <Td label="Результат" colSpan={7}>{emptyListText(list, "Заявок пока нет.")}</Td>
                </tr>
              ) : null}
              {rows.map((row) => (
                <tr key={row.id}>
                  <Td label="Что случилось"><span className="block max-w-md break-words whitespace-pre-line">{row.description}</span></Td>
                  <Td label="Телефон"><PhoneLink phone={row.phone} /></Td>
                  <Td label="Услуга">{row.category}</Td>
                  <Td label="Город">{row.city}</Td>
                  <Td label="Подана">{row.createdOn}</Td>
                  <Td label="Статус"><Badge tone={row.status === "new" ? "warning" : "success"}>{leadStatusLabel[row.status]}</Badge></Td>
                  <Td label="Действие">
                    {canWrite && row.status === "new" ? (
                      <Button disabled={list.refreshing || pending.has(`requests:${row.id}`)} onClick={() => { if (window.confirm(`Связались с клиентом ${row.phone}? Заявка уйдёт из новых, вернуть её будет нельзя.`)) adminActions.contactRequest(row.id); }}>Связались</Button>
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
