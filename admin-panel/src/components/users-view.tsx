"use client";

import { useDeskList } from "@/lib/desk-list";
import { roleLabel, userStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import { toneForUser } from "./view-tones";
import type { AdminUser } from "@/lib/types";
import { Badge, Button, DeskState, emptyListText, LinkedMark, ListStatus, PageHeader, Pager, Panel, PhoneLink, SearchBox, Table, Td, Th } from "./ui";

const searchText = (user: AdminUser) => [user.name, user.phone, user.city, user.role];

export function UsersView() {
  const { users, totals } = useAdminData();
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  const list = useDeskList("users", users, totals?.users, searchText);
  const rows = list.rows;
  return (
    <>
      <PageHeader title="Пользователи" hint="Блокировка снимает доступ к API. Админа заблокировать из этой таблицы нельзя." />
      <SearchBox label="Найти по имени, телефону или городу" value={list.query} onChange={list.setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <ListStatus list={list} />
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Имя</Th>
              <Th>Телефон</Th>
              <Th>Роль</Th>
              <Th>Город</Th>
              <Th>Статус</Th>
              <Th>Действие</Th>
            </tr>
          </thead>
          <tbody>
            {rows.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={6}>{emptyListText(list, "Пользователей пока нет.")}</Td>
              </tr>
            ) : null}
            {rows.map((user) => (
              <tr key={user.id}>
                <Td label="Имя">
                  {user.name || <span className="text-muted">Без имени</span>}
                  {user.verified ? <span className="ml-2"><Badge tone="success">Проверено</Badge></span> : null}
                  <LinkedMark list={list} id={user.id} />
                </Td>
                <Td label="Телефон"><PhoneLink phone={user.phone} /></Td>
                <Td label="Роль">{roleLabel[user.role]}</Td>
                <Td label="Город">{user.city}</Td>
                <Td label="Статус"><Badge tone={toneForUser(user.status)}>{userStatusLabel[user.status]}</Badge></Td>
                <Td label="Действие">
                  {!canWrite || user.panel || user.status === "deleted" ? (
                    <span className="text-muted">{user.isAdmin ? "Администратор" : user.panel ? "Модератор" : "—"}</span>
                  ) : user.status === "active" ? (
                    <Button tone="danger" disabled={list.refreshing || pending.has(`users:${user.id}`)} onClick={() => { if (window.confirm(`Заблокировать «${user.name || "Без имени"}», ${user.phone}? Доступ к приложению закроется сразу.`)) adminActions.block(user.id, user.name || user.phone || undefined); }}>Заблокировать</Button>
                  ) : (
                    <Button tone="ghost" disabled={list.refreshing || pending.has(`users:${user.id}`)} onClick={() => adminActions.unblock(user.id, user.name || user.phone || undefined)}>Разблокировать</Button>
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
