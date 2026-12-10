"use client";

import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import { Button, DeskState, PageHeader, Panel, Table, Td, Th } from "./ui";
export function CategoriesView() {
  const { categories } = useAdminData();
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  return (
    <>
      <PageHeader title="Категории" hint="Цены отклика и открытия контакта в сомони. Включение пишет в каталог." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Русский</Th>
              <Th>Тоҷикӣ</Th>
              <Th>Слаг</Th>
              <Th>Отклик</Th>
              <Th>Контакт</Th>
              <Th>Статус</Th>
            </tr>
          </thead>
          <tbody>
            {categories.map((row) => (
              <tr key={row.id}>
                <Td label="Русский">{row.nameRu}</Td>
                <Td label="Тоҷикӣ">{row.nameTg}</Td>
                <Td label="Слаг">{row.slug}</Td>
                <Td label="Отклик">{row.leadPrice}</Td>
                <Td label="Контакт">{row.contactPrice}</Td>
                <Td label="Статус">
                  {canWrite ? (
                    <Button
                      tone={row.active ? "ghost" : "primary"}
                      disabled={pending.has(`categories:${row.id}`)}
                      onClick={() => adminActions.toggleCategory(row.id, !row.active)}
                    >
                      {row.active ? "Активна" : "Скрыта"}
                    </Button>
                  ) : (
                    <span className="text-muted">{row.active ? "Активна" : "Скрыта"}</span>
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
