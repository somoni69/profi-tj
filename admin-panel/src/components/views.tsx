"use client";

import Link from "next/link";
import { DEMO_TODAY, deskStats } from "@/lib/demo";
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
import { adminActions, useAdminData } from "@/lib/store";
import type { InvoiceStatus, KycStatus, OrderStatus, ReportStatus, UserStatus } from "@/lib/types";
import { Badge, Button, PageHeader, Panel, Table, Td, Th } from "./ui";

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
  const data = useAdminData();
  const stats = deskStats(data, DEMO_TODAY);
  const cards = [
    { href: "/verifications", label: "Новые KYC-заявки", value: String(stats.pendingKyc), hint: "Ожидают проверки паспорта" },
    { href: "/orders", label: "Заказы за сегодня", value: String(stats.ordersToday), hint: "Опубликованные 30 ноября" },
    { href: "/invoices", label: "Пополнения за сегодня", value: `${stats.topupsToday} TJS`, hint: "Оплаченные счета" },
    { href: "/reports", label: "Открытые жалобы", value: String(stats.openReports), hint: "UGC-модерация" },
  ];

  return (
    <>
      <PageHeader title="Обзор" hint="Счётчики как на дашборде Filament. Цифры из демо-среза 30 ноября 2026." />
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {cards.map((card) => (
          <Link key={card.href} href={card.href} className="rounded-2xl bg-white p-5 ring-1 ring-line">
            <p className="text-sm text-muted">{card.label}</p>
            <p className="mt-2 text-3xl font-semibold tracking-tight text-navy">{card.value}</p>
            <p className="mt-2 text-sm text-muted">{card.hint}</p>
          </Link>
        ))}
      </div>
    </>
  );
}

export function UsersView() {
  const { users } = useAdminData();
  return (
    <>
      <PageHeader title="Пользователи" hint="Блокировка снимает доступ к API. Админа заблокировать из этой таблицы нельзя." />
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
            {users.map((user) => (
              <tr key={user.id}>
                <Td>
                  {user.name}
                  {user.verified ? <span className="ml-2"><Badge tone="success">Паспорт проверен</Badge></span> : null}
                </Td>
                <Td>{user.phone}</Td>
                <Td>{roleLabel[user.role]}</Td>
                <Td>{user.city}</Td>
                <Td><Badge tone={toneForUser(user.status)}>{userStatusLabel[user.status]}</Badge></Td>
                <Td>
                  {user.isAdmin ? (
                    <span className="text-muted">Администратор</span>
                  ) : user.status === "active" ? (
                    <Button tone="danger" onClick={() => adminActions.block(user.id)}>Заблокировать</Button>
                  ) : (
                    <Button tone="ghost" onClick={() => adminActions.unblock(user.id)}>Разблокировать</Button>
                  )}
                </Td>
              </tr>
            ))}
          </tbody>
        </Table>
      </Panel>
    </>
  );
}

export function CategoriesView() {
  const { categories } = useAdminData();
  return (
    <>
      <PageHeader title="Категории" hint="Цены отклика и открытия контакта в сомони. На сервере их меняет Filament." />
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
                <Td>{row.nameRu}</Td>
                <Td>{row.nameTg}</Td>
                <Td>{row.slug}</Td>
                <Td>{row.leadPrice}</Td>
                <Td>{row.contactPrice}</Td>
                <Td>
                  <Button
                    tone={row.active ? "ghost" : "primary"}
                    onClick={() => adminActions.toggleCategory(row.id, !row.active)}
                  >
                    {row.active ? "Активна" : "Скрыта"}
                  </Button>
                </Td>
              </tr>
            ))}
          </tbody>
        </Table>
      </Panel>
    </>
  );
}

export function OrdersView() {
  const { orders } = useAdminData();
  return (
    <>
      <PageHeader title="Заказы" hint="Отмена в боевой админке идёт через сервис заказов и возвращает деньги мастерам. Здесь меняется только статус демо-строки." />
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
            {orders.map((row) => (
              <tr key={row.id}>
                <Td>{row.title}</Td>
                <Td>{row.clientName}</Td>
                <Td>{row.category}</Td>
                <Td>{row.city}</Td>
                <Td>{row.budget ?? "Договорная"}</Td>
                <Td><Badge tone={toneForOrder(row.status)}>{orderStatusLabel[row.status]}</Badge></Td>
                <Td>
                  {row.status === "published" || row.status === "in_progress" ? (
                    <Button tone="danger" onClick={() => adminActions.cancelOrder(row.id)}>Отменить</Button>
                  ) : (
                    <span className="text-muted">—</span>
                  )}
                </Td>
              </tr>
            ))}
          </tbody>
        </Table>
      </Panel>
    </>
  );
}

export function VerificationsView() {
  const { verifications } = useAdminData();
  return (
    <>
      <PageHeader title="Паспорта" hint="Фото паспорта в этой панели не показываются: они только во временной ссылке Filament на 5 минут." />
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
            {verifications.map((row) => (
              <tr key={row.id}>
                <Td>{row.userName}</Td>
                <Td>{row.phone}</Td>
                <Td>{row.submittedOn}</Td>
                <Td>
                  <Badge tone={toneForKyc(row.status)}>{kycStatusLabel[row.status]}</Badge>
                  {row.reason ? <p className="mt-1 text-xs text-muted">{row.reason}</p> : null}
                </Td>
                <Td>
                  {row.status === "pending" ? (
                    <div className="flex gap-2">
                      <Button onClick={() => adminActions.approveKyc(row.id)}>Одобрить</Button>
                      <Button tone="danger" onClick={() => adminActions.rejectKyc(row.id, "Фото нечитаемо")}>
                        Отклонить
                      </Button>
                    </div>
                  ) : (
                    <span className="text-muted">Решение принято</span>
                  )}
                </Td>
              </tr>
            ))}
          </tbody>
        </Table>
      </Panel>
    </>
  );
}

export function ReportsView() {
  const { reports } = useAdminData();
  return (
    <>
      <PageHeader title="Жалобы" hint="UGC-модерация: спам, мошенничество, оскорбления. Гость тоже может пожаловаться." />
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
            {reports.map((row) => (
              <tr key={row.id}>
                <Td>{row.target}</Td>
                <Td>{reasonLabel[row.reason]}</Td>
                <Td>{row.comment}</Td>
                <Td><Badge tone={toneForReport(row.status)}>{reportStatusLabel[row.status]}</Badge></Td>
                <Td>
                  {row.status === "pending" ? (
                    <div className="flex gap-2">
                      <Button onClick={() => adminActions.resolveReport(row.id)}>Решить</Button>
                      <Button tone="ghost" onClick={() => adminActions.dismissReport(row.id)}>Отклонить</Button>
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
    </>
  );
}

export function LeadsView() {
  const { leads } = useAdminData();
  return (
    <>
      <PageHeader title="Лиды с лендинга" hint="Заявки «стать усто» до запуска приложения. Новую можно отметить как «связались»." />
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
            {leads.map((row) => (
              <tr key={row.id}>
                <Td>{row.name}</Td>
                <Td>{row.phone}</Td>
                <Td>{row.city}</Td>
                <Td>{row.category}</Td>
                <Td><Badge tone={row.status === "new" ? "warning" : "success"}>{leadStatusLabel[row.status]}</Badge></Td>
                <Td>
                  {row.status === "new" ? (
                    <Button onClick={() => adminActions.contactLead(row.id)}>Связались</Button>
                  ) : (
                    <span className="text-muted">—</span>
                  )}
                </Td>
              </tr>
            ))}
          </tbody>
        </Table>
      </Panel>
    </>
  );
}

export function InvoicesView() {
  const { invoices } = useAdminData();
  return (
    <>
      <PageHeader title="Счета" hint="Пополнения кошелька. Зачисление делает вебхук банка, вручную сумму не меняем." />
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
            {invoices.map((row) => (
              <tr key={row.id}>
                <Td>{row.userName}</Td>
                <Td>{row.provider}</Td>
                <Td>{row.amount} TJS</Td>
                <Td><Badge tone={toneForInvoice(row.status)}>{invoiceStatusLabel[row.status]}</Badge></Td>
                <Td>{row.paidOn ?? "—"}</Td>
              </tr>
            ))}
          </tbody>
        </Table>
      </Panel>
    </>
  );
}

export function LedgerView() {
  const { ledger } = useAdminData();
  return (
    <>
      <PageHeader title="Журнал кошелька" hint="Только чтение. Баланс меняется строками ledger, править сумму здесь нельзя." />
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
            {ledger.map((row) => (
              <tr key={row.id}>
                <Td>{row.userName}</Td>
                <Td>{ledgerTypeLabel[row.type]}</Td>
                <Td>{row.amount}</Td>
                <Td>{row.balanceType === "bonus" ? "Бонус" : "Основной"}</Td>
                <Td>{row.balanceAfter}</Td>
                <Td>{row.description}</Td>
              </tr>
            ))}
          </tbody>
        </Table>
      </Panel>
    </>
  );
}
