"use client";

import { leadStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import { Badge, Button, DeskState, PageHeader, Panel, Table, Td, Th, TruncationNotice } from "./ui";
export function LeadsView() {
  const { leads, totals } = useAdminData();
  const truncated = (totals?.leads ?? 0) > leads.length;
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  return (
    <>
      <PageHeader title="Лиды с лендинга" hint="Заявки «стать усто» до запуска приложения. Новую можно отметить как «связались»." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <TruncationNotice shown={leads.length} total={totals?.leads} />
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
            {leads.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={7}>{truncated ? "В показанных строках ничего нет." : "Заявок пока нет."}</Td>
              </tr>
            ) : null}
            {leads.map((row) => (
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
      </DeskState>
    </>
  );
}
