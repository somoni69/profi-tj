"use client";

import { useId, useRef, useState } from "react";
import { useDeskList } from "@/lib/desk-list";
import { kycStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStatus } from "@/lib/store";
import type { KycRow } from "@/lib/types";
import { toneForKyc } from "./view-tones";
import { Badge, Button, DeskState, emptyListText, ListStatus, PageHeader, Pager, Panel, PhoneLink, SearchBox, Table, Td, Th } from "./ui";

/** Ник пишет сам мастер: в ссылку попадает только имя, в котором есть буква или цифра. */
const USERNAME_PATTERN = /^(?=.*[A-Za-z0-9])[A-Za-z0-9._]+$/;

function SocialLink({ network, username }: { network: "Instagram" | "Telegram"; username?: string | null }) {
  if (!username) return <span className="text-muted">—</span>;
  if (!USERNAME_PATTERN.test(username)) return <span className="break-all">{username}</span>;
  const href = network === "Instagram" ? `https://www.instagram.com/${username}/` : `https://t.me/${username}`;
  return (
    <a
      href={href}
      target="_blank"
      rel="noopener noreferrer"
      aria-label={`${network}: ${username}, откроется в новой вкладке`}
      className="font-semibold break-all text-primary hover:underline"
    >
      {username}
    </a>
  );
}

function RemoveBadge({ id, name, busy }: { id: string; name: string; busy: boolean }) {
  const [reason, setReason] = useState("");
  const [missing, setMissing] = useState(false);
  const inputRef = useRef<HTMLInputElement>(null);
  const errorId = useId();

  return (
    <div className="flex w-full flex-col items-stretch gap-2">
      <label className="block w-full text-left text-xs text-muted md:max-w-xs">
        Причина снятия
        <input
          ref={inputRef}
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
            inputRef.current?.focus();
            return;
          }
          if (window.confirm(`Снять «Проверено» у «${name}»? Отметка пропадёт из анкеты.`)) {
            adminActions.rejectKyc(id, reason, name);
          }
        }}
      >
        Снять
      </Button>
      {missing ? <p id={errorId} role="alert" className="text-xs text-danger-text">Напишите причину снятия.</p> : null}
    </div>
  );
}

function BadgeAction({ row, refreshing }: { row: KycRow; refreshing: boolean }) {
  const busy = useAdminPending().has(`verifications:${row.id}`) || refreshing;
  const name = row.userName || row.phone || "Мастер";

  if (row.status === "approved") return <RemoveBadge id={row.id} name={name} busy={busy} />;
  if (row.status === "rejected") {
    return (
      <Button
        disabled={busy}
        onClick={() => {
          if (window.confirm(`Вернуть «Проверено» мастеру «${name}»? Отметка снова появится в анкете.`)) {
            adminActions.approveKyc(row.id, name);
          }
        }}
      >
        Вернуть
      </Button>
    );
  }
  return <span className="text-muted">—</span>;
}

const searchText = (row: KycRow) => [row.userName, row.phone, row.instagram, row.telegram];

export function VerificationsView() {
  const { verifications, totals } = useAdminData();
  const list = useDeskList("verifications", verifications, totals?.verifications, searchText);
  const rows = list.rows;
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  return (
    <>
      <PageHeader title="Проверка" hint="«Проверено» мастер получает сам, когда указывает Instagram или Telegram при регистрации. Ники видны только здесь." />
      <SearchBox label="Найти по имени или телефону мастера" value={list.query} onChange={list.setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <ListStatus list={list} />
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Мастер</Th>
              <Th>Телефон</Th>
              <Th>Instagram</Th>
              <Th>Telegram</Th>
              <Th>Дата</Th>
              <Th>Статус</Th>
              <Th>Действие</Th>
            </tr>
          </thead>
          <tbody>
            {rows.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={7}>{emptyListText(list, "Проверенных мастеров пока нет.")}</Td>
              </tr>
            ) : null}
            {rows.map((row) => (
              <tr key={row.id}>
                <Td label="Мастер">{row.userName || <span className="text-muted">Без имени</span>}</Td>
                <Td label="Телефон"><PhoneLink phone={row.phone} /></Td>
                <Td label="Instagram"><SocialLink network="Instagram" username={row.instagram} /></Td>
                <Td label="Telegram"><SocialLink network="Telegram" username={row.telegram} /></Td>
                <Td label="Дата">{row.submittedOn}</Td>
                <Td label="Статус">
                  <Badge tone={toneForKyc(row.status)}>{kycStatusLabel[row.status] ?? row.status}</Badge>
                  {row.reason ? <p className="mt-1 text-xs text-muted">{row.reason}</p> : null}
                </Td>
                <Td label="Действие">
                  {canWrite ? <BadgeAction row={row} refreshing={list.refreshing} /> : <span className="text-muted">—</span>}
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
