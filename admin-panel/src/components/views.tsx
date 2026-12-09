"use client";

import Link from "next/link";
import { useState } from "react";
import { matchesQuery } from "@/lib/search";
import {
  invoiceStatusLabel,
  kycStatusLabel,
  leadStatusLabel,
  ledgerTypeLabel,
  orderStatusLabel,
  reasonLabel,
  reportStatusLabel,
  roleLabel,
  userStatusLabel,
} from "@/lib/labels";
import { adminActions, loadDesk, useAdminData, useAdminPending, useAdminRole, useAdminStats, useAdminStatus } from "@/lib/store";
import type { InvoiceStatus, KycStatus, OrderStatus, ReportStatus, UserStatus } from "@/lib/types";
import { Badge, Button, DeskState, PageHeader, Panel, SearchBox, Table, Td, Th } from "./ui";

function toneForUser(status: UserStatus) {
  return status === "active" ? "success" : "danger";
}
function toneForOrder(status: OrderStatus) {
  if (status === "published") return "primary";
  if (status === "in_progress") return "warning";
  if (status === "completed") return "success";
  return "danger";
}
function toneForKyc(status: KycStatus) {
  if (status === "pending") return "warning";
  if (status === "approved") return "success";
  return "danger";
}
function toneForReport(status: ReportStatus) {
  if (status === "pending") return "warning";
  if (status === "resolved") return "success";
  return "neutral";
}
function toneForInvoice(status: InvoiceStatus) {
  if (status === "paid") return "success";
  if (status === "pending") return "warning";
  return "danger";
}

export function DashboardView() {
  const stats = useAdminStats();
  const status = useAdminStatus();
  const cards = [
    { href: "/verifications", label: "Новые KYC-заявки", value: String(stats.pendingKyc), hint: "Ожидают проверки паспорта" },
    { href: "/orders", label: "Заказы за сегодня", value: String(stats.ordersToday), hint: "Созданные сегодня" },
    { href: "/invoices", label: "Пополнения за сегодня", value: `${stats.topupsToday} TJS`, hint: "Оплаченные счета" },
    { href: "/reports", label: "Открытые жалобы", value: String(stats.openReports), hint: "UGC-модерация" },
  ];

  return (
    <>
      <PageHeader title="Обзор" hint="Счётчики с сервера. Фото паспорта здесь не показываются." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
        <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
          {cards.map((card) => (
            <Link
              key={card.href}
              href={card.href}
              className="rounded-2xl bg-white p-5 ring-1 ring-line transition-colors duration-150 ease-[cubic-bezier(0.23,1,0.32,1)] hover:bg-primary-light"
            >
              <p className="text-sm text-muted">{card.label}</p>
              <p className="mt-2 text-3xl font-semibold tracking-tight text-navy">{card.value}</p>
              <p className="mt-2 text-sm text-muted">{card.hint}</p>
            </Link>
          ))}
        </div>
      </DeskState>
    </>
  );
}

export function UsersView() {
  const { users } = useAdminData();
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  const [query, setQuery] = useState("");
  const rows = users.filter((user) => matchesQuery([user.name, user.phone, user.city, user.role], query));
  return (
    <>
      <PageHeader title="Пользователи" hint="Блокировка снимает доступ к API. Админа заблокировать из этой таблицы нельзя." />
      <SearchBox label="Найти по имени, телефону или городу" value={query} onChange={setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Имя</Th>
              <Th>Телефон</Th>
              <Th>Роль</Th>
              <Th>Город</Th>
              <Th>Статус</Th>
              <Th>Действие</Th>
            </tr>
          </thead>
          <tbody>
            {rows.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={6}>Никого не нашли. Измените запрос.</Td>
              </tr>
            ) : null}
            {rows.map((user) => (
              <tr key={user.id}>
                <Td label="Имя">
                  {user.name}
                  {user.verified ? <span className="ml-2"><Badge tone="success">Паспорт проверен</Badge></span> : null}
                </Td>
                <Td label="Телефон">{user.phone}</Td>
                <Td label="Роль">{roleLabel[user.role]}</Td>
                <Td label="Город">{user.city}</Td>
                <Td label="Статус"><Badge tone={toneForUser(user.status)}>{userStatusLabel[user.status]}</Badge></Td>
                <Td label="Действие">
                  {!canWrite || user.panel || user.status === "deleted" ? (
                    <span className="text-muted">{user.isAdmin ? "Администратор" : user.panel ? "Модератор" : "—"}</span>
                  ) : user.status === "active" ? (
                    <Button tone="danger" disabled={pending.has(`users:${user.id}`)} onClick={() => adminActions.block(user.id)}>Заблокировать</Button>
                  ) : (
                    <Button tone="ghost" disabled={pending.has(`users:${user.id}`)} onClick={() => adminActions.unblock(user.id)}>Разблокировать</Button>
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

export function CategoriesView() {
  const { categories } = useAdminData();
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  return (
    <>
      <PageHeader title="Категории" hint="Цены отклика и открытия контакта в сомони. Включение пишет в каталог." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Русский</Th>
              <Th>Тоҷикӣ</Th>
              <Th>Слаг</Th>
              <Th>Отклик</Th>
              <Th>Контакт</Th>
              <Th>Статус</Th>
            </tr>
          </thead>
          <tbody>
            {categories.map((row) => (
              <tr key={row.id}>
                <Td label="Русский">{row.nameRu}</Td>
                <Td label="Тоҷикӣ">{row.nameTg}</Td>
                <Td label="Слаг">{row.slug}</Td>
                <Td label="Отклик">{row.leadPrice}</Td>
                <Td label="Контакт">{row.contactPrice}</Td>
                <Td label="Статус">
                  {canWrite ? (
                    <Button
                      tone={row.active ? "ghost" : "primary"}
                      disabled={pending.has(`categories:${row.id}`)}
                      onClick={() => adminActions.toggleCategory(row.id, !row.active)}
                    >
                      {row.active ? "Активна" : "Скрыта"}
                    </Button>
                  ) : (
                    <span className="text-muted">{row.active ? "Активна" : "Скрыта"}</span>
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

export function OrdersView() {
  const { orders } = useAdminData();
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  const [query, setQuery] = useState("");
  const rows = orders.filter((row) => matchesQuery([row.title, row.clientName, row.city, row.category], query));
  return (
    <>
      <PageHeader title="Заказы" hint="Отмена идёт через сервис заказов и возвращает деньги за отклики. Телефон и адрес клиента здесь не показываются." />
      <SearchBox label="Найти заказ, клиента или город" value={query} onChange={setQuery} />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Заказ</Th>
              <Th>Клиент</Th>
              <Th>Категория</Th>
              <Th>Город</Th>
              <Th>Бюджет</Th>
              <Th>Статус</Th>
              <Th>Действие</Th>
            </tr>
          </thead>
          <tbody>
            {rows.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={7}>Заказов не нашли. Измените запрос.</Td>
              </tr>
            ) : null}
            {rows.map((row) => (
              <tr key={row.id}>
                <Td label="Заказ">{row.title}</Td>
                <Td label="Клиент">{row.clientName}</Td>
                <Td label="Категория">{row.category}</Td>
                <Td label="Город">{row.city}</Td>
                <Td label="Бюджет">{row.budget ?? "Договорная"}</Td>
                <Td label="Статус"><Badge tone={toneForOrder(row.status)}>{orderStatusLabel[row.status]}</Badge></Td>
                <Td label="Действие">
                  {canWrite && (row.status === "published" || row.status === "in_progress") ? (
                    <Button tone="danger" disabled={pending.has(`orders:${row.id}`)} onClick={() => adminActions.cancelOrder(row.id)}>Отменить</Button>
                  ) : (
                    <span className="text-muted">—</span>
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

function KycDecision({ id }: { id: string }) {
  const [reason, setReason] = useState("");
  const [missing, setMissing] = useState(false);
  const busy = useAdminPending().has(`verifications:${id}`);

  return (
    <div className="flex w-full flex-col items-stretch gap-2 md:items-end">
      <Button disabled={busy} onClick={() => adminActions.approveKyc(id)}>Одобрить</Button>
      <label className="block w-full text-left text-xs text-muted md:max-w-xs">
        Причина отказа
        <input
          value={reason}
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
  const { verifications } = useAdminData();
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  return (
    <>
      <PageHeader title="Паспорта" hint="Фото паспорта в этой панели не показываются: они только во временной ссылке Filament на 5 минут." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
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
                <Td label="Результат" colSpan={5}>Заявок на проверку нет.</Td>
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
                    <KycDecision id={row.id} />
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

export function ReportsView() {
  const { reports } = useAdminData();
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  return (
    <>
      <PageHeader title="Жалобы" hint="UGC-модерация: спам, мошенничество, оскорбления. Гость тоже может пожаловаться." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Объект</Th>
              <Th>Причина</Th>
              <Th>Комментарий</Th>
              <Th>Статус</Th>
              <Th>Действие</Th>
            </tr>
          </thead>
          <tbody>
            {reports.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={5}>Жалоб нет.</Td>
              </tr>
            ) : null}
            {reports.map((row) => (
              <tr key={row.id}>
                <Td label="Объект">{row.target}</Td>
                <Td label="Причина">{reasonLabel[row.reason]}</Td>
                <Td label="Комментарий">{row.comment}</Td>
                <Td label="Статус"><Badge tone={toneForReport(row.status)}>{reportStatusLabel[row.status]}</Badge></Td>
                <Td label="Действие">
                  {canWrite && row.status === "pending" ? (
                    <div className="flex flex-wrap justify-end gap-2">
                      <Button disabled={pending.has(`reports:${row.id}`)} onClick={() => adminActions.resolveReport(row.id)}>Решить</Button>
                      <Button tone="ghost" disabled={pending.has(`reports:${row.id}`)} onClick={() => adminActions.dismissReport(row.id)}>Отклонить</Button>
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
      </DeskState>
    </>
  );
}

export function LeadsView() {
  const { leads } = useAdminData();
  const canWrite = useAdminRole() === "admin";
  const status = useAdminStatus();
  const pending = useAdminPending();
  return (
    <>
      <PageHeader title="Лиды с лендинга" hint="Заявки «стать усто» до запуска приложения. Новую можно отметить как «связались»." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
      <Panel>
        <Table>
          <thead>
            <tr>
              <Th>Имя</Th>
              <Th>Телефон</Th>
              <Th>Город</Th>
              <Th>Категория</Th>
              <Th>Статус</Th>
              <Th>Действие</Th>
            </tr>
          </thead>
          <tbody>
            {leads.length === 0 ? (
              <tr>
                <Td label="Результат" colSpan={6}>Заявок пока нет.</Td>
              </tr>
            ) : null}
            {leads.map((row) => (
              <tr key={row.id}>
                <Td label="Имя">{row.name}</Td>
                <Td label="Телефон">{row.phone}</Td>
                <Td label="Город">{row.city}</Td>
                <Td label="Категория">{row.category}</Td>
                <Td label="Статус"><Badge tone={row.status === "new" ? "warning" : "success"}>{leadStatusLabel[row.status]}</Badge></Td>
                <Td label="Действие">
                  {canWrite && row.status === "new" ? (
                    <Button disabled={pending.has(`leads:${row.id}`)} onClick={() => adminActions.contactLead(row.id)}>Связались</Button>
                  ) : (
                    <span className="text-muted">—</span>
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

export function InvoicesView() {
  const { invoices } = useAdminData();
  const status = useAdminStatus();
  return (
    <>
      <PageHeader title="Счета" hint="Пополнения кошелька. Зачисление делает вебхук банка, вручную сумму не меняем." />
      <DeskState status={status} onRetry={() => void loadDesk()}>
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
                <Td label="Результат" colSpan={5}>Счетов пока нет.</Td>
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
