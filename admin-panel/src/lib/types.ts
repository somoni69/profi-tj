/** Разделы с поиском по всей базе: `GET /api/v1/admin/{раздел}`. */
export const DESK_LISTS = [
  "users",
  "orders",
  "verifications",
  "reports",
  "leads",
  "requests",
  "invoices",
  "ledger",
] as const;
export type DeskListName = (typeof DESK_LISTS)[number];

export type UserStatus = "active" | "blocked" | "deleted";
export type UserRole = "client" | "specialist";
export type OrderStatus = "published" | "in_progress" | "completed" | "cancelled";
/** `pending` остался только у заявок с паспортом, пока бэкенд не обновлён. */
export type KycStatus = "pending" | "approved" | "rejected";
export type ReportStatus = "pending" | "resolved" | "dismissed";
export type LeadStatus = "new" | "contacted";
export type InvoiceStatus = "pending" | "paid" | "failed" | "cancelled";
export type LedgerType =
  | "topup"
  | "bid_charge"
  | "bid_refund"
  | "vip_boost"
  | "subscription"
  | "account_closure";

export interface AdminUser {
  id: string;
  name: string;
  phone: string;
  role: UserRole;
  status: UserStatus;
  city: string;
  verified: boolean;
  isAdmin: boolean;
  panel: boolean;
}

export interface CategoryRow {
  id: string;
  nameRu: string;
  nameTg: string;
  slug: string;
  leadPrice: string;
  contactPrice: string;
  active: boolean;
}

export interface OrderRow {
  id: string;
  title: string;
  clientName: string;
  category: string;
  city: string;
  status: OrderStatus;
  budget: string | null;
  createdOn: string;
}

export interface KycRow {
  id: string;
  userName: string;
  phone: string;
  /** Ники видны только в панели. Прежний бэкенд этих ключей не присылает. */
  instagram?: string | null;
  telegram?: string | null;
  status: KycStatus;
  submittedOn: string;
  reason: string | null;
}

export interface ReportRow {
  id: string;
  target: string;
  reason: "spam" | "fraud" | "abuse" | "other";
  status: ReportStatus;
  comment: string;
  createdOn: string;
}

export interface LeadRow {
  id: string;
  name: string;
  phone: string;
  city: string;
  category: string;
  status: LeadStatus;
  createdOn: string;
}

/** Заявка заказчика с сайта: телефон не подтверждён, разбирает администратор. */
export interface ClientRequestRow {
  id: string;
  phone: string;
  description: string;
  city: string;
  category: string;
  status: LeadStatus;
  createdOn: string;
}

export interface InvoiceRow {
  id: string;
  userName: string;
  provider: "smartpay" | "alif" | "dcnext" | "eskhata";
  amount: string;
  status: InvoiceStatus;
  paidOn: string | null;
}

export interface LedgerRow {
  id: string;
  userName: string;
  type: LedgerType;
  amount: string;
  balanceType: "real" | "bonus";
  balanceAfter: string;
  description: string;
  createdOn: string;
}

export type AdminActionCode =
  | "user.block"
  | "user.unblock"
  | "category.create"
  | "category.update"
  | "category.delete"
  | "category.toggle"
  | "order.cancel"
  | "kyc.approve"
  | "kyc.reject"
  | "kyc.revoke"
  | "report.resolve"
  | "report.dismiss"
  | "lead.contacted"
  | "request.contacted";

export type AdminActionTargetType =
  | "user"
  | "category"
  | "order"
  | "verification"
  | "report"
  | "lead"
  | "request";

export interface AdminActionRow {
  id: string;
  actorId: string;
  actorName: string;
  action: AdminActionCode;
  targetType: AdminActionTargetType;
  targetId: string | null;
  meta: Record<string, unknown> | null;
  createdAt: string;
}

export interface AdminData {
  // Аддитивный ключ бэкенда: общее число строк по каждой коллекции.
  // Списки по-прежнему обрезаны (последние N), totals нужен только для честной плашки усечения.
  totals?: Partial<Record<string, number>>;
  users: AdminUser[];
  categories: CategoryRow[];
  orders: OrderRow[];
  verifications: KycRow[];
  reports: ReportRow[];
  leads: LeadRow[];
  /** Необязательно: бэкенд до этой версии ключ не присылает. */
  requests?: ClientRequestRow[];
  invoices: InvoiceRow[];
  ledger: LedgerRow[];
}

export interface DeskStats {
  ordersToday: number;
  topupsToday: string;
  openReports: number;
}
