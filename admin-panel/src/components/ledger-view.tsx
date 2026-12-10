"use client";

import { ledgerTypeLabel } from "@/lib/labels";
import { loadDesk, useAdminData, useAdminStatus } from "@/lib/store";
import { DeskState, PageHeader, Panel, Table, Td, Th } from "./ui";
export function LedgerView() {
  const { ledger } = useAdminData();
  const status = useAdminStatus();
  return (
    <>
      <PageHeader title="Журнал кошелька" hint="Только чтение. Баланс меняется строками ledger, править сумму здесь нельзя." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Мастер</Th>
              <Th>Тип</Th>
              <Th>Сумма</Th>
              <Th>Баланс</Th>
              <Th>После</Th>
              <Th>Описание</Th>
            </tr>
          </thead>
          <tbody>
            {ledger.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={6}>Движений по кошельку пока нет.</Td>
              </tr>
            ) : null}
            {ledger.map((row) => (
              <tr key={row.id}>
                <Td label="Мастер">{row.userName}</Td>
                <Td label="Тип">{ledgerTypeLabel[row.type]}</Td>
                <Td label="Сумма">{row.amount}</Td>
                <Td label="Баланс">{row.balanceType === "bonus" ? "Бонус" : "Основной"}</Td>
                <Td label="После">{row.balanceAfter}</Td>
                <Td label="Описание">{row.description}</Td>
              </tr>
            ))}
          </tbody>
        </Table>
      </Panel>
      </DeskState>
    </>
  );
}
