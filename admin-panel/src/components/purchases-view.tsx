"use client";

import { useId, useState } from "react";
import { useDeskList } from "@/lib/desk-list";
import { planLabel, purchaseStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminStatus } from "@/lib/store";
import type { PurchaseRow } from "@/lib/types";
import { PaymentsNotice } from "./payments-notice";
import { ReasonAction } from "./reason-action";
import { toneForPurchase } from "./view-tones";
import { Badge, Button, DeskState, emptyListText, ListStatus, PageHeader, Pager, Panel, PhoneLink, SearchBox, Table, Td, Th } from "./ui";

const searchText = (row: PurchaseRow) => [row.userName, row.phone, row.comment];
const NONE: PurchaseRow[] = [];

export function purchaseTitle(row: PurchaseRow): string {
  if (row.kind === "chat") return `Чат с мастером: ${row.specialistName ?? "аккаунт удалён"}`;
  if (row.kind === "company") return row.periodDays ? `Тариф компании, дней: ${row.periodDays}` : "Тариф компании";
  return `Пакет «${planLabel[row.planCode ?? ""] ?? row.planCode}», откликов: ${row.responses}`;
}

const inputClass = "mt-1 w-full rounded-lg border border-line px-2 py-2 text-base text-navy md:text-sm";

function CompanyTerms({ row, busy }: { row: PurchaseRow; busy: boolean }) {
  const [amount, setAmount] = useState("");
  const [days, setDays] = useState("30");
  const [invalid, setInvalid] = useState(false);
  const errorId = useId();
  const price = amount.trim().replace(",", ".");
  const valid = /^\d{1,7}(\.\d{1,2})?$/.test(price) && Number(price) >= 1 && Number(price) <= 1_000_000
    && /^\d{1,4}$/.test(days) && Number(days) >= 1 && Number(days) <= 3660;
  return (
    <div className="flex flex-col gap-2">
      <label className="text-left text-xs text-muted">
        Цена, сомони
        <input value={amount} inputMode="decimal" aria-describedby={invalid ? errorId : undefined} onChange={(event) => { setAmount(event.target.value); setInvalid(false); }} className={inputClass} />
      </label>
      <label className="text-left text-xs text-muted">
        Срок, дней
        <input value={days} inputMode="numeric" aria-describedby={invalid ? errorId : undefined} onChange={(event) => { setDays(event.target.value); setInvalid(false); }} className={inputClass} />
      </label>
      <Button
        disabled={busy}
        onClick={() => {
          if (!valid) {
            setInvalid(true);
            return;
          }
          if (window.confirm(`Компания «${row.userName}» заплатила ${price} сомони за ${days} дн.? Тариф включится сразу.`)) {
            adminActions.payPurchase(row.id, { amount_tjs: price, period_days: Number(days) });
          }
        }}
      >
        Оплачено
      </Button>
      {invalid ? (
        <p id={errorId} role="alert" className="text-xs text-danger-text">
          Цена — от 1 до 1 000 000 сомони, срок — от 1 до 3660 дней.
        </p>
      ) : null}
    </div>
  );
}

export function PurchasesView() {
  const { purchases = NONE, totals } = useAdminData();
  const list = useDeskList("purchases", purchases, totals?.purchases, searchText);
  const status = useAdminStatus();
  const pending = useAdminPending();
  return (
    <>
      <PageHeader title="Оплаты" hint="Нажимайте «Оплачено» только когда деньги пришли: доступ откроется сразу, отменить это нельзя." />
      <PaymentsNotice />
      <SearchBox label="Найти по имени, телефону или комментарию" value={list.query} onChange={list.setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
        <ListStatus list={list} />
        <Panel>
          <Table>
            <thead>
              <tr>
                <Th>Кто платит</Th>
                <Th>За что</Th>
                <Th>Сумма</Th>
                <Th>Комментарий</Th>
                <Th>Дата</Th>
                <Th>Статус</Th>
                <Th>Действие</Th>
              </tr>
            </thead>
            <tbody>
              {list.rows.length === 0 ? (
                <tr>
                  <Td label="Результат" colSpan={7}>{emptyListText(list, "Заявок на оплату пока нет.")}</Td>
                </tr>
              ) : null}
              {list.rows.map((row) => {
                const busy = list.refreshing || pending.has(`purchases:${row.id}`);
                return (
                  <tr key={row.id}>
                    <Td label="Кто платит">
                      <p>{row.userName}</p>
                      <PhoneLink phone={row.phone} />
                    </Td>
                    <Td label="За что">{purchaseTitle(row)}</Td>
                    <Td label="Сумма">{row.amount ? `${row.amount} TJS` : "Договорная"}</Td>
                    <Td label="Комментарий">{row.comment || <span className="text-muted">—</span>}</Td>
                    <Td label="Дата">{row.createdOn}</Td>
                    <Td label="Статус">
                      <Badge tone={toneForPurchase(row.status)}>{purchaseStatusLabel[row.status]}</Badge>
                      {row.reason ? <p className="mt-1 text-xs text-muted">{row.reason}</p> : null}
                    </Td>
                    <Td label="Действие">
                      {row.status === "pending" ? (
                        <div className="flex flex-col gap-3">
                          {row.kind === "company" ? (
                            <CompanyTerms row={row} busy={busy} />
                          ) : (
                            <Button
                              disabled={busy}
                              onClick={() => {
                                if (window.confirm(`Пришло ${row.amount} сомони от «${row.userName}»? Доступ откроется сразу.`)) adminActions.payPurchase(row.id);
                              }}
                            >
                              Оплачено
                            </Button>
                          )}
                          <ReasonAction
                            label="Причина отказа"
                            button="Отклонить"
                            question={`Отклонить заявку «${row.userName}»? Причину человек увидит.`}
                            disabled={busy}
                            onSubmit={(reason) => adminActions.rejectPurchase(row.id, reason)}
                          />
                        </div>
                      ) : (
                        <span className="text-muted">—</span>
                      )}
                    </Td>
                  </tr>
                );
              })}
            </tbody>
          </Table>
        </Panel>
        <Pager page={list.page} lastPage={list.lastPage} loading={list.loading} onPage={list.setPage} />
      </DeskState>
    </>
  );
}
