"use client";

import { useState } from "react";
import { kycStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import { PassportPhotos } from "./passport-photos";
import { toneForKyc } from "./view-tones";
import { Badge, Button, DeskState, PageHeader, Panel, Table, Td, Th, TruncationNotice } from "./ui";

function KycDecision({ id, name }: { id: string; name: string }) {
  const [seen, setSeen] = useState(false);
  const [reason, setReason] = useState("");
  const [missing, setMissing] = useState(false);
  const busy = useAdminPending().has(`verifications:${id}`);

  return (
    <div className="flex w-full flex-col items-stretch gap-2">
      <PassportPhotos id={id} name={name} onSeen={() => setSeen(true)} />
      <Button
        disabled={busy}
        onClick={() => {
          const question = seen
            ? `Одобрить «${name}»? В профиле появится «Проверено».`
            : "Вы не посмотрели оба фото. Всё равно одобрить? В профиле появится «Проверено».";
          if (window.confirm(question)) {
            adminActions.approveKyc(id);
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
          onChange={(event) => {
            setReason(event.target.value);
            setMissing(false);
          }}
          className="mt-1 w-full rounded-lg border border-line px-2 py-2 text-sm text-navy"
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
          adminActions.rejectKyc(id, reason);
        }}
      >
        Отклонить
      </Button>
      {missing ? <p className="text-xs text-danger-text">Напишите причину отказа.</p> : null}
    </div>
  );
}

export function VerificationsView() {
  const { verifications, totals } = useAdminData();
  const truncated = (totals?.verifications ?? 0) > verifications.length;
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  return (
    <>
      <PageHeader title="Проверка" hint="Откройте фото, сверьте паспорт с селфи и примите решение. Ссылка на фото живёт 5 минут." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <TruncationNotice shown={verifications.length} total={totals?.verifications} />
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
            {verifications.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={5}>{truncated ? "В показанных строках ничего нет." : "Заявок на проверку нет."}</Td>
              </tr>
            ) : null}
            {verifications.map((row) => (
              <tr key={row.id}>
                <Td label="Мастер">{row.userName}</Td>
                <Td label="Телефон">{row.phone}</Td>
                <Td label="Подана">{row.submittedOn}</Td>
                <Td label="Статус">
                  <Badge tone={toneForKyc(row.status)}>{kycStatusLabel[row.status]}</Badge>
                  {row.reason ? <p className="mt-1 text-xs text-muted">{row.reason}</p> : null}
                </Td>
                <Td label="Решение">
                  {canWrite && row.status === "pending" ? (
                    <KycDecision id={row.id} name={row.userName || "Мастер"} />
                  ) : (
                    <span className="text-muted">Решение принято</span>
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
