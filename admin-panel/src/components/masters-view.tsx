"use client";

import { useDeskList } from "@/lib/desk-list";
import { masterStatusLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminStatus } from "@/lib/store";
import type { MasterRow } from "@/lib/types";
import { ReasonAction } from "./reason-action";
import { toneForMaster } from "./view-tones";
import { Badge, Button, DeskState, emptyListText, ListStatus, PageHeader, Pager, Panel, PhoneLink, SearchBox, Table, Td, Th } from "./ui";

const searchText = (row: MasterRow) => [row.name, row.phone];
const NONE: MasterRow[] = [];

export function MastersView() {
  const { masters = NONE, totals } = useAdminData();
  const list = useDeskList("masters", masters, totals?.masters, searchText);
  const status = useAdminStatus();
  const pending = useAdminPending();
  return (
    <>
      <PageHeader title="Мастера" hint="Новый мастер виден в приложении и на сайте только после одобрения." />
      <SearchBox label="Найти мастера по имени" value={list.query} onChange={list.setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
        <ListStatus list={list} />
        <Panel>
          <Table>
            <thead>
              <tr>
                <Th>Мастер</Th>
                <Th>Услуги</Th>
                <Th>О себе</Th>
                <Th>Дата</Th>
                <Th>Статус</Th>
                <Th>Действие</Th>
              </tr>
            </thead>
            <tbody>
              {list.rows.length === 0 ? (
                <tr>
                  <Td label="Результат" colSpan={6}>{emptyListText(list, "Анкет пока нет.")}</Td>
                </tr>
              ) : null}
              {list.rows.map((row) => {
                const name = row.name || row.phone || "Мастер";
                const busy = list.refreshing || pending.has(`masters:${row.id}`);
                return (
                  <tr key={row.id}>
                    <Td label="Мастер">
                      <p>{row.name || <span className="text-muted">Без имени</span>}</p>
                      {row.phone ? <PhoneLink phone={row.phone} /> : null}
                      <p className="text-xs text-muted">{row.city || "Город не указан"}</p>
                    </Td>
                    <Td label="Услуги">{row.services.join(", ") || <span className="text-muted">Не указаны</span>}</Td>
                    <Td label="О себе">
                      <p className="break-words">{row.bio || <span className="text-muted">Пусто</span>}</p>
                      <p className="text-xs text-muted">Опыт, лет: {row.experienceYears}</p>
                    </Td>
                    <Td label="Дата">{row.createdOn}</Td>
                    <Td label="Статус">
                      <Badge tone={toneForMaster(row.status)}>{masterStatusLabel[row.status]}</Badge>
                      {row.reason ? <p className="mt-1 text-xs text-muted">{row.reason}</p> : null}
                    </Td>
                    <Td label="Действие">
                      <div className="flex flex-col gap-2">
                        {row.status !== "approved" ? (
                          <Button
                            disabled={busy}
                            onClick={() => {
                              if (window.confirm(`Одобрить мастера «${name}»? Анкету увидят клиенты.`)) adminActions.approveMaster(row.id, name);
                            }}
                          >
                            Одобрить
                          </Button>
                        ) : null}
                        {row.status !== "declined" ? (
                          <ReasonAction
                            label="Причина отказа"
                            button={row.status === "approved" ? "Снять с показа" : "Отклонить"}
                            question={`Скрыть мастера «${name}» от клиентов? Причину он увидит.`}
                            disabled={busy}
                            onSubmit={(reason) => adminActions.declineMaster(row.id, reason, name)}
                          />
                        ) : null}
                      </div>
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
