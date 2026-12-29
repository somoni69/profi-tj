import type {
  AdminActionCode,
  AdminActionTargetType,
  KycStatus,
  LeadStatus,
  MasterStatus,
  OrderStatus,
  PurchaseStatus,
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
  pending: "Старая заявка",
  approved: "Проверено",
  rejected: "Снято",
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

export const masterStatusLabel: Record<MasterStatus, string> = {
  pending: "Ждёт проверки",
  approved: "Одобрен",
  declined: "Отклонён",
};

export const purchaseStatusLabel: Record<PurchaseStatus, string> = {
  pending: "Ждёт оплаты",
  paid: "Оплачено",
  rejected: "Отклонено",
};

export const planLabel: Record<string, string> = {
  usto: "Усто",
  usto_plus: "Усто+",
  usto_pro: "Усто Про",
};

/** Неизвестная единица даёт пустую строку, а не «undefined». */
export const priceUnitLabel: Record<string, string> = {
  project: "за работу",
  hour: "в час",
  m2: "за м²",
  item: "за шт.",
};

export const reasonLabel = {
  spam: "Спам",
  fraud: "Мошенничество",
  abuse: "Оскорбление",
  other: "Другое",
} as const;

export const adminActionLabels: Record<AdminActionCode, string> = {
  "user.block": "Блокировка пользователя",
  "user.unblock": "Разблокировка пользователя",
  "category.create": "Создание категории",
  "category.update": "Правка категории",
  "category.delete": "Удаление категории",
  "category.toggle": "Включение/выключение категории",
  "order.cancel": "Отмена заказа",
  "kyc.approve": "«Проверено» выдано",
  "kyc.reject": "Отказ в «Проверено»",
  "kyc.revoke": "«Проверено» снято",
  "report.resolve": "Жалоба решена",
  "report.dismiss": "Жалоба отклонена",
  "lead.contacted": "Связь с лидом",
  "request.contacted": "Связь с клиентом",
  "master.approve": "Мастер одобрен",
  "master.decline": "Мастер отклонён",
  "purchase.paid": "Оплата подтверждена",
  "purchase.reject": "Оплата отклонена",
  "review.hide": "Отзыв скрыт",
};

export const adminTargetLabels: Record<AdminActionTargetType, string> = {
  user: "Пользователь",
  category: "Категория",
  order: "Заказ",
  verification: "Проверка",
  report: "Жалоба",
  lead: "Лид",
  request: "Заявка клиента",
  purchase: "Оплата",
  review: "Отзыв",
};

export const adminActionCodes = [
  "user.block",
  "user.unblock",
  "category.create",
  "category.update",
  "category.delete",
  "category.toggle",
  "order.cancel",
  "kyc.approve",
  "kyc.reject",
  "kyc.revoke",
  "report.resolve",
  "report.dismiss",
  "lead.contacted",
  "request.contacted",
  "master.approve",
  "master.decline",
  "purchase.paid",
  "purchase.reject",
  "review.hide",
] as const satisfies readonly AdminActionCode[];

export const adminTargetTypes = [
  "user",
  "category",
  "order",
  "verification",
  "report",
  "lead",
  "request",
  "purchase",
  "review",
] as const satisfies readonly AdminActionTargetType[];

/** Неизвестный код показываем как есть — журнал не должен молчать о новом действии. */
export function actionTitle(action: string): string {
  const labels: Partial<Record<AdminActionCode, string>> = adminActionLabels;
  return labels[action as AdminActionCode] ?? action;
}

export function targetTitle(targetType: string): string {
  const labels: Partial<Record<AdminActionTargetType, string>> = adminTargetLabels;
  return labels[targetType as AdminActionTargetType] ?? targetType;
}

/** Ключи деталей в `meta`: сервер шлёт английские, панель показывает по-русски. */
export const adminMetaLabels: Record<string, string> = {
  from: "было",
  to: "стало",
  status: "статус",
  reason: "причина",
  active: "активна",
  is_active: "активна",
  name_ru: "название",
  name_tg: "название (тадж.)",
  slug: "адрес",
  kind: "вид",
  amount: "сумма",
  sort_order: "порядок",
  parent_id: "раздел изменён",
  icon_svg: "иконка изменена",
};

/** Значения статусов в `meta` — те же слова, что и в остальных разделах панели. */
export const adminMetaValueLabels: Record<string, string> = {
  active: "активен",
  blocked: "заблокирован",
  deleted: "удалён",
  pending: "в ожидании",
  approved: "одобрен",
  rejected: "отклонён",
  resolved: "решена",
  dismissed: "отклонена",
  cancelled: "отменён",
  contacted: "связались",
  published: "опубликован",
  in_progress: "в работе",
  completed: "завершён",
  chat: "чат с мастером",
  responses: "пакет откликов",
  company: "тариф компании",
};

/** Ключ детали: известный — по-русски, неизвестный — как прислал сервер. */
export function metaKeyLabel(key: string): string {
  return adminMetaLabels[key] ?? key;
}

/** Значение детали: известные статусы — по-русски, остальное как есть. */
export function metaValueLabel(value: string): string {
  return adminMetaValueLabels[value] ?? value;
}
