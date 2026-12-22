"use client";

import { useState } from "react";
import { matchesQuery } from "@/lib/search";
import { roleLabel, userStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import { toneForUser } from "./view-tones";
import { Badge, Button, DeskState, PageHeader, Panel, SearchBox, Table, Td, Th, TruncationNotice } from "./ui";
export function UsersView() {
  const { users, totals } = useAdminData();
  const truncated = (totals?.users ?? 0) > users.length;
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  const [query, setQuery] = useState("");
  const rows = users.filter((user) => matchesQuery([user.name, user.phone, user.city, user.role], query));
  return (
    <>
      <PageHeader title="Пользователи" hint="Блокировка снимает доступ к API. Админа заблокировать из этой таблицы нельзя." />
      <SearchBox label="Найти по имени, телефону или городу" value={query} onChange={setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <TruncationNotice shown={users.length} total={totals?.users} />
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
                <Td label="Результат" colSpan={6}>{truncated ? "В показанных строках не нашли. Измените запрос." : "Никого не нашли. Измените запрос."}</Td>
              </tr>
            ) : null}
            {rows.map((user) => (
              <tr key={user.id}>
                <Td label="Имя">
                  {user.name}
                  {user.verified ? <span className="ml-2"><Badge tone="success">Паспорт проверен</Badge></span> : null}
                </Td>
                <Td label="Телефон">{user.phone}</Td>
                <Td label="Роль">{roleLabel[user.role]}</Td>
                <Td label="Город">{user.city}</Td>
                <Td label="Статус"><Badge tone={toneForUser(user.status)}>{userStatusLabel[user.status]}</Badge></Td>
                <Td label="Действие">
                  {!canWrite || user.panel || user.status === "deleted" ? (
                    <span className="text-muted">{user.isAdmin ? "Администратор" : user.panel ? "Модератор" : "—"}</span>
                  ) : user.status === "active" ? (
                    <Button tone="danger" disabled={pending.has(`users:${user.id}`)} onClick={() => { if (window.confirm(`Заблокировать «${user.name}»? Доступ к приложению закроется сразу.`)) adminActions.block(user.id); }}>Заблокировать</Button>
                  ) : (
                    <Button tone="ghost" disabled={pending.has(`users:${user.id}`)} onClick={() => adminActions.unblock(user.id)}>Разблокировать</Button>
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
