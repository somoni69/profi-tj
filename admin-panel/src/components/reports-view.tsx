"use client";

import { useDeskList } from "@/lib/desk-list";
import { reasonLabel, reportStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import type { ReportRow } from "@/lib/types";
import { toneForReport } from "./view-tones";
import { Badge, Button, DeskState, emptyListText, ListStatus, PageHeader, Pager, Panel, SearchBox, Table, Td, Th } from "./ui";

const searchText = (row: ReportRow) => [row.target, row.comment];

export function ReportsView() {
  const { reports, totals } = useAdminData();
  const list = useDeskList("reports", reports, totals?.reports, searchText);
  const rows = list.rows;
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  return (
    <>
      <PageHeader title="Жалобы" hint="UGC-модерация: спам, мошенничество, оскорбления. Гость тоже может пожаловаться." />
      <SearchBox label="Найти по комментарию или объекту жалобы" value={list.query} onChange={list.setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <ListStatus list={list} />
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
            {rows.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={6}>{emptyListText(list, "Жалоб нет.")}</Td>
              </tr>
            ) : null}
            {rows.map((row) => (
              <tr key={row.id}>
                <Td label="Объект">{row.target}</Td>
                <Td label="Причина">{reasonLabel[row.reason]}</Td>
                <Td label="Комментарий">{row.comment}</Td>
                <Td label="Подана">{row.createdOn}</Td>
                <Td label="Статус"><Badge tone={toneForReport(row.status)}>{reportStatusLabel[row.status]}</Badge></Td>
                <Td label="Действие">
                  {canWrite && row.status === "pending" ? (
                    <div className="flex flex-wrap justify-end gap-2">
                      <Button disabled={list.refreshing || pending.has(`reports:${row.id}`)} onClick={() => { if (window.confirm(`Отметить жалобу на «${row.target}» решённой? Вернуть её в работу нельзя. Блокировку или отмену заказа это не делает.`)) adminActions.resolveReport(row.id); }}>Решить</Button>
                      {row.canHideReview ? (
                        <Button tone="danger" disabled={list.refreshing || pending.has(`reports:${row.id}`)} onClick={() => { if (window.confirm(`Скрыть отзыв «${row.target}»? Он пропадёт из анкеты и из рейтинга, жалоба закроется.`)) adminActions.hideReview(row.id); }}>Скрыть отзыв</Button>
                      ) : null}
                      <Button tone="ghost" disabled={list.refreshing || pending.has(`reports:${row.id}`)} onClick={() => { if (window.confirm(`Отклонить жалобу на «${row.target}» как необоснованную? Вернуть её в работу нельзя.`)) adminActions.dismissReport(row.id); }}>Отклонить</Button>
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
      <Pager page={list.page} lastPage={list.lastPage} loading={list.loading} onPage={list.setPage} />
      </DeskState>
    </>
  );
}
