"use client";

import { leadStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import { Badge, Button, DeskState, PageHeader, Panel, Table, Td, Th, TruncationNotice } from "./ui";

export function RequestsView() {
  const { requests = [], totals } = useAdminData();
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  return (
    <>
      <PageHeader title="Заявки клиентов" hint="Людям с сайта нужен мастер. Позвоните и отметьте заявку как «связались»." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
        <TruncationNotice shown={requests.length} total={totals?.requests} />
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
              {requests.length === 0 ? (
                <tr>
                  <Td label="Результат" colSpan={7}>Заявок пока нет.</Td>
                </tr>
              ) : null}
              {requests.map((row) => (
                <tr key={row.id}>
                  <Td label="Что случилось"><span className="block max-w-md break-words whitespace-pre-line">{row.description}</span></Td>
                  <Td label="Телефон"><a href={`tel:${row.phone}`} className="font-semibold whitespace-nowrap text-primary hover:underline">{row.phone}</a></Td>
                  <Td label="Услуга">{row.category}</Td>
                  <Td label="Город">{row.city}</Td>
                  <Td label="Подана">{row.createdOn}</Td>
                  <Td label="Статус"><Badge tone={row.status === "new" ? "warning" : "success"}>{leadStatusLabel[row.status]}</Badge></Td>
                  <Td label="Действие">
                    {canWrite && row.status === "new" ? (
                      <Button disabled={pending.has(`requests:${row.id}`)} onClick={() => adminActions.contactRequest(row.id)}>Связались</Button>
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
