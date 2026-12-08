import type {
  InvoiceStatus,
  KycStatus,
  LeadStatus,
  LedgerType,
  OrderStatus,
  ReportStatus,
  UserRole,
  UserStatus,
} from "./types";

export const userStatusLabel: Record<UserStatus, string> = {
  active: "Активен",
  blocked: "Заблокирован",
  deleted: "Удалён",
};

export const roleLabel: Record<UserRole, string> = {
  client: "Клиент",
  specialist: "Мастер",
};

export const orderStatusLabel: Record<OrderStatus, string> = {
  published: "Опубликован",
  in_progress: "В работе",
  completed: "Завершён",
  cancelled: "Отменён",
};

export const kycStatusLabel: Record<KycStatus, string> = {
  pending: "На проверке",
  approved: "Паспорт проверен",
  rejected: "Отклонён",
};

export const reportStatusLabel: Record<ReportStatus, string> = {
  pending: "Открыта",
  resolved: "Решена",
  dismissed: "Отклонена",
};

export const leadStatusLabel: Record<LeadStatus, string> = {
  new: "Новая",
  contacted: "Связались",
};

export const invoiceStatusLabel: Record<InvoiceStatus, string> = {
  pending: "Ожидает",
  paid: "Оплачен",
  failed: "Ошибка",
  cancelled: "Отменён",
};

export const ledgerTypeLabel: Record<LedgerType, string> = {
  topup: "Пополнение",
  bid_charge: "Отклик",
  bid_refund: "Возврат отклика",
  vip_boost: "Поднятие",
  subscription: "Подписка",
  account_closure: "Закрытие счёта",
};

export const reasonLabel = {
  spam: "Спам",
  fraud: "Мошенничество",
  abuse: "Оскорбление",
  other: "Другое",
} as const;
