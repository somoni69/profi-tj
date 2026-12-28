"use client";

import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import { Badge, Button, DeskState, PageHeader, Panel, Table, Td, Th, TruncationNotice } from "./ui";
export function CategoriesView() {
  const { categories, totals } = useAdminData();
  const truncated = (totals?.categories ?? 0) > categories.length;
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  return (
    <>
      <PageHeader title="Категории" hint="Цены отклика и открытия контакта в сомони. Включение пишет в каталог." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <TruncationNotice shown={categories.length} total={totals?.categories} />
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
              <Th>Действие</Th>
            </tr>
          </thead>
          <tbody>
            {categories.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={7}>{truncated ? "В показанных строках ничего нет." : "Категорий пока нет."}</Td>
              </tr>
            ) : null}
            {categories.map((row) => (
              <tr key={row.id}>
                <Td label="Русский">{row.nameRu}</Td>
                <Td label="Тоҷикӣ">{row.nameTg}</Td>
                <Td label="Слаг">{row.slug}</Td>
                <Td label="Отклик">{row.leadPrice}</Td>
                <Td label="Контакт">{row.contactPrice}</Td>
                <Td label="Статус"><Badge tone={row.active ? "success" : "neutral"}>{row.active ? "Активна" : "Скрыта"}</Badge></Td>
                <Td label="Действие">
                  {canWrite ? (
                    <Button
                      tone="ghost"
                      disabled={pending.has(`categories:${row.id}`)}
                      onClick={() => {
                        if (row.active && !window.confirm(`Скрыть «${row.nameRu}» из каталога? Клиенты перестанут её видеть.`)) return;
                        adminActions.toggleCategory(row.id, !row.active);
                      }}
                    >
                      {row.active ? "Скрыть" : "Включить"}
                    </Button>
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
