"use client";

import { reasonLabel, reportStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import { toneForReport } from "./view-tones";
import { Badge, Button, DeskState, PageHeader, Panel, Table, Td, Th, TruncationNotice } from "./ui";
export function ReportsView() {
  const { reports, totals } = useAdminData();
  const truncated = (totals?.reports ?? 0) > reports.length;
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  return (
    <>
      <PageHeader title="Жалобы" hint="UGC-модерация: спам, мошенничество, оскорбления. Гость тоже может пожаловаться." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <TruncationNotice shown={reports.length} total={totals?.reports} />
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Объект</Th>
              <Th>Причина</Th>
              <Th>Комментарий</Th>
              <Th>Подана</Th>
              <Th>Статус</Th>
              <Th>Действие</Th>
            </tr>
          </thead>
          <tbody>
            {reports.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={6}>{truncated ? "В показанных строках ничего нет." : "Жалоб нет."}</Td>
              </tr>
            ) : null}
            {reports.map((row) => (
              <tr key={row.id}>
                <Td label="Объект">{row.target}</Td>
                <Td label="Причина">{reasonLabel[row.reason]}</Td>
                <Td label="Комментарий">{row.comment}</Td>
                <Td label="Подана">{row.createdOn}</Td>
                <Td label="Статус"><Badge tone={toneForReport(row.status)}>{reportStatusLabel[row.status]}</Badge></Td>
                <Td label="Действие">
                  {canWrite && row.status === "pending" ? (
                    <div className="flex flex-wrap justify-end gap-2">
                      <Button disabled={pending.has(`reports:${row.id}`)} onClick={() => adminActions.resolveReport(row.id)}>Решить</Button>
                      <Button tone="ghost" disabled={pending.has(`reports:${row.id}`)} onClick={() => adminActions.dismissReport(row.id)}>Отклонить</Button>
                    </div>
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
