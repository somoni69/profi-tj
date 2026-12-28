"use client";

import { useId, useState } from "react";
import { useDeskList } from "@/lib/desk-list";
import { kycStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import type { KycRow } from "@/lib/types";
import { PassportPhotos } from "./passport-photos";
import { toneForKyc } from "./view-tones";
import { Badge, Button, DeskState, emptyListText, ListStatus, PageHeader, Pager, Panel, PhoneLink, SearchBox, Table, Td, Th } from "./ui";

function KycDecision({ id, name, refreshing }: { id: string; name: string; refreshing: boolean }) {
  const [seen, setSeen] = useState(false);
  const [reason, setReason] = useState("");
  const [missing, setMissing] = useState(false);
  const errorId = useId();
  const busy = useAdminPending().has(`verifications:${id}`) || refreshing;

  return (
    <div className="flex w-full flex-col items-stretch gap-2">
      <PassportPhotos id={id} name={name} onSeen={() => setSeen(true)} />
      <Button
        disabled={busy}
        onClick={() => {
          const question = seen
            ? `Одобрить «${name}»? В профиле появится «Проверено».`
            : `Вы не посмотрели оба фото. Всё равно одобрить «${name}»? В профиле появится «Проверено».`;
          if (window.confirm(question)) {
            adminActions.approveKyc(id, name);
          }
        }}
      >
        Одобрить
      </Button>
      <label className="block w-full text-left text-xs text-muted md:max-w-xs">
        Причина отказа
        <input
          value={reason}
          maxLength={500}
          aria-invalid={missing || undefined}
          aria-describedby={missing ? errorId : undefined}
          onChange={(event) => {
            setReason(event.target.value);
            setMissing(false);
          }}
          className="mt-1 w-full rounded-lg border border-line px-2 py-2 text-base text-navy md:text-sm"
        />
      </label>
      <Button
        tone="danger"
        disabled={busy}
        onClick={() => {
          if (!reason.trim()) {
            setMissing(true);
            return;
          }
          adminActions.rejectKyc(id, reason, name);
        }}
      >
        Отклонить
      </Button>
      {missing ? <p id={errorId} role="alert" className="text-xs text-danger-text">Напишите причину отказа.</p> : null}
    </div>
  );
}

const searchText = (row: KycRow) => [row.userName, row.phone];

export function VerificationsView() {
  const { verifications, totals } = useAdminData();
  const list = useDeskList("verifications", verifications, totals?.verifications, searchText);
  const rows = list.rows;
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  return (
    <>
      <PageHeader title="Проверка" hint="Откройте фото, сверьте паспорт с селфи и примите решение. Ссылка на фото живёт 5 минут." />
      <SearchBox label="Найти по имени или телефону мастера" value={list.query} onChange={list.setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <ListStatus list={list} />
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Мастер</Th>
              <Th>Телефон</Th>
              <Th>Подана</Th>
              <Th>Статус</Th>
              <Th>Решение</Th>
            </tr>
          </thead>
          <tbody>
            {rows.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={5}>{emptyListText(list, "Заявок на проверку нет.")}</Td>
              </tr>
            ) : null}
            {rows.map((row) => (
              <tr key={row.id}>
                <Td label="Мастер">{row.userName || <span className="text-muted">Без имени</span>}</Td>
                <Td label="Телефон"><PhoneLink phone={row.phone} /></Td>
                <Td label="Подана">{row.submittedOn}</Td>
                <Td label="Статус">
                  <Badge tone={toneForKyc(row.status)}>{kycStatusLabel[row.status]}</Badge>
                  {row.reason ? <p className="mt-1 text-xs text-muted">{row.reason}</p> : null}
                </Td>
                <Td label="Решение">
                  {canWrite && row.status === "pending" ? (
                    <KycDecision id={row.id} name={row.userName || row.phone || "Мастер"} refreshing={list.refreshing} />
                  ) : (
                    <span className="text-muted">Решение принято</span>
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
