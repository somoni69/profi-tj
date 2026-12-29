"use client";

import { useDeskList } from "@/lib/desk-list";
import { masterStatusLabel, priceUnitLabel } from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminStatus } from "@/lib/store";
import type { MasterRow } from "@/lib/types";
import { Avatar, PhotoGallery } from "./photos";
import { ReasonAction } from "./reason-action";
import { toneForMaster } from "./view-tones";
import { Badge, Button, DeskState, emptyListText, LinkedMark, ListStatus, PageHeader, Pager, Panel, PhoneLink, SearchBox, Table, Td, Th } from "./ui";

const searchText = (row: MasterRow) => [row.name, row.phone];
const NONE: MasterRow[] = [];

/** Чего нет в анкете, где нет ничего: одобрять такую почти всегда рано. */
function emptyProfile(row: MasterRow): string | null {
  const hasServices = row.services.length > 0 || Boolean(row.prices?.length);
  if (hasServices || row.bio.trim() || row.portfolio?.length) return null;
  // Прежний бэкенд фото не присылает: об их отсутствии не говорим.
  return row.portfolio ? "нет услуг, описания и фото работ" : "нет услуг и описания";
}

function Services({ row }: { row: MasterRow }) {
  if (!row.prices?.length) return row.services.join(", ") || <span className="text-muted">Не указаны</span>;
  return (
    <ul className="space-y-1.5">
      {row.prices.map(({ service, from, unit }, index) => (
        <li key={index}>
          <p>{service || "Услуга без названия"}</p>
          <p className="text-xs text-muted">
            {from ? `от ${from} TJS ${priceUnitLabel[unit ?? ""] ?? ""}`.trim() : "Цена не указана"}
          </p>
        </li>
      ))}
    </ul>
  );
}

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
                <Th>Услуги и цены</Th>
                <Th>О себе</Th>
                <Th>Фото работ</Th>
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
                const missing = emptyProfile(row);
                const busy = list.refreshing || pending.has(`masters:${row.id}`);
                return (
                  <tr key={row.id}>
                    <Td label="Мастер">
                      <div className="flex flex-row-reverse items-start gap-3 md:flex-row">
                        <Avatar url={row.avatarUrl} name={name} />
                        <div className="min-w-0">
                          <p className="break-words">{row.name || <span className="text-muted">Без имени</span>}</p>
                          {row.phone ? <PhoneLink phone={row.phone} /> : null}
                          <p className="text-xs text-muted">{row.city || "Город не указан"}</p>
                          <LinkedMark list={list} id={row.id} />
                        </div>
                      </div>
                    </Td>
                    <Td label="Услуги и цены"><Services row={row} /></Td>
                    <Td label="О себе">
                      <p className="break-words">{row.bio || <span className="text-muted">Пусто</span>}</p>
                      <p className="text-xs text-muted">Опыт, лет: {row.experienceYears}</p>
                    </Td>
                    <Td label="Фото работ">
                      {row.portfolio ? <PhotoGallery photos={row.portfolio} name={name} /> : <span className="text-muted">—</span>}
                    </Td>
                    <Td label="Статус">
                      <Badge tone={toneForMaster(row.status)}>{masterStatusLabel[row.status]}</Badge>
                      {row.reason ? <p className="mt-1 text-xs text-muted">{row.reason}</p> : null}
                      <p className="mt-1 text-xs text-muted">Анкета от {row.createdOn}</p>
                      {missing ? (
                        <p className="mt-2 rounded-lg bg-accent-light px-2 py-1.5 text-xs font-semibold text-amber-800 ring-1 ring-amber-200">
                          Анкета пустая: {missing}
                        </p>
                      ) : null}
                    </Td>
                    <Td label="Действие">
                      <div className="flex flex-col gap-2">
                        {row.status !== "approved" ? (
                          <Button
                            disabled={busy}
                            onClick={() => {
                              if (window.confirm(`Одобрить мастера «${name}»?${missing ? ` Анкета пустая: ${missing}.` : ""} Анкету увидят клиенты.`)) adminActions.approveMaster(row.id, name);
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
