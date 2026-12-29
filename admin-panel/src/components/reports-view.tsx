"use client";

import Link from "next/link";
import { useDeskList } from "@/lib/desk-list";
import { reasonLabel, reportStatusLabel } from "@/lib/labels";
import { reportLinks } from "@/lib/report-links";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import type { ReportRow } from "@/lib/types";
import { toneForReport } from "./view-tones";
import { Badge, Button, DeskState, emptyListText, ListStatus, PageHeader, Pager, Panel, SearchBox, Table, Td, Th } from "./ui";

const searchText = (row: ReportRow) => [row.target, row.comment];

export function ReportsView() {
  const data = useAdminData();
  const { reports, totals } = data;
  const list = useDeskList("reports", reports, totals?.reports, searchText);
  const rows = list.rows;
  const role = useAdminRole();
  const canWrite = role === "admin";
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
                <Td label="Объект">
                  <p className="break-words">{row.target}</p>
                  {reportLinks(row, data, role).map((link) => (
                    <p key={link.href} className="mt-1">
                      <Link href={link.href} className="inline-block py-2 text-sm font-semibold text-primary hover:underline md:py-0">
                        {link.label}
                      </Link>
                    </p>
                  ))}
                </Td>
                <Td label="Причина">{reasonLabel[row.reason]}</Td>
                <Td label="Комментарий">{row.comment}</Td>
                <Td label="Подана">{row.createdOn}</Td>
                <Td label="Статус"><Badge tone={toneForReport(row.status)}>{reportStatusLabel[row.status]}</Badge></Td>
                <Td label="Действие">
                  {/* Решённая жалоба не скрывает отзыв сама: кнопка остаётся, пока он виден. */}
                  {canWrite && (row.status === "pending" || row.canHideReview) ? (
                    <div className="flex flex-wrap justify-end gap-2">
                      {row.status === "pending" ? (
                        <Button disabled={list.refreshing || pending.has(`reports:${row.id}`)} onClick={() => { if (window.confirm(`Отметить жалобу на «${row.target}» решённой? Вернуть её в работу нельзя. Блокировку, отмену заказа или скрытие отзыва это не делает.`)) adminActions.resolveReport(row.id); }}>Решить</Button>
                      ) : null}
                      {row.canHideReview ? (
                        <Button tone="danger" disabled={list.refreshing || pending.has(`reports:${row.id}`)} onClick={() => { if (window.confirm(`Скрыть отзыв «${row.target}»? Он пропадёт из анкеты и из рейтинга${row.status === "pending" ? ", жалоба закроется" : ""}.`)) adminActions.hideReview(row.id); }}>Скрыть отзыв</Button>
                      ) : null}
                      {row.status === "pending" ? (
                        <Button tone="ghost" disabled={list.refreshing || pending.has(`reports:${row.id}`)} onClick={() => { if (window.confirm(`Отклонить жалобу на «${row.target}» как необоснованную? Вернуть её в работу нельзя.`)) adminActions.dismissReport(row.id); }}>Отклонить</Button>
                      ) : null}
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
