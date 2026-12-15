"use client";

import { invoiceStatusLabel } from "@/lib/labels";
import { loadDesk, useAdminData, useAdminStatus } from "@/lib/store";
import { toneForInvoice } from "./view-tones";
import { Badge, DeskState, PageHeader, Panel, Table, Td, Th, TruncationNotice } from "./ui";
export function InvoicesView() {
  const { invoices, totals } = useAdminData();
  const truncated = (totals?.invoices ?? 0) > invoices.length;
  const status = useAdminStatus();
  return (
    <>
      <PageHeader title="Счета" hint="Пополнения кошелька. Зачисление делает вебхук банка, вручную сумму не меняем." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <TruncationNotice shown={invoices.length} total={totals?.invoices} />
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Мастер</Th>
              <Th>Провайдер</Th>
              <Th>Сумма</Th>
              <Th>Статус</Th>
              <Th>Оплачен</Th>
            </tr>
          </thead>
          <tbody>
            {invoices.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={5}>{truncated ? "В показанных строках ничего нет." : "Счетов пока нет."}</Td>
              </tr>
            ) : null}
            {invoices.map((row) => (
              <tr key={row.id}>
                <Td label="Мастер">{row.userName}</Td>
                <Td label="Провайдер">{row.provider}</Td>
                <Td label="Сумма">{row.amount} TJS</Td>
                <Td label="Статус"><Badge tone={toneForInvoice(row.status)}>{invoiceStatusLabel[row.status]}</Badge></Td>
                <Td label="Оплачен">{row.paidOn ?? "—"}</Td>
              </tr>
            ))}
          </tbody>
        </Table>
      </Panel>
      </DeskState>
    </>
  );
}
