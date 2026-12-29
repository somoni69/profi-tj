/** Разделы с поиском по всей базе: `GET /api/v1/admin/{раздел}`. */
export const DESK_LISTS = [
  "users",
  "orders",
  "verifications",
  "reports",
  "leads",
  "requests",
  "masters",
  "purchases",
] as const;
export type DeskListName = (typeof DESK_LISTS)[number];

export type UserStatus = "active" | "blocked" | "deleted";
export type UserRole = "client" | "specialist";
export type OrderStatus = "published" | "in_progress" | "completed" | "cancelled";
/** `pending` остался только у заявок с паспортом, пока бэкенд не обновлён. */
export type KycStatus = "pending" | "approved" | "rejected";
export type ReportStatus = "pending" | "resolved" | "dismissed";
export type LeadStatus = "new" | "contacted";
export type MasterStatus = "pending" | "approved" | "declined";
export type PurchaseKind = "chat" | "responses" | "company";
export type PurchaseStatus = "pending" | "paid" | "rejected";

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
  canHideReview?: boolean;
  /** «user», «order» или «review». Прежний бэкенд этих трёх ключей не присылает. */
  targetType?: string;
  targetId?: string | null;
  /** Сам человек, клиент заказа или автор отзыва. */
  targetUserId?: string | null;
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

export interface PortfolioPhoto {
  id: string;
  url: string;
}

export interface ServicePrice {
  service: string;
  from: string | null;
  unit: string | null;
}

export interface MasterRow {
  id: string;
  name: string;
  /** Модератору телефон не приходит. */
  phone: string;
  city: string;
  services: string[];
  experienceYears: number;
  /** Прежний бэкенд этих трёх ключей не присылает. */
  avatarUrl?: string | null;
  portfolio?: PortfolioPhoto[];
  prices?: ServicePrice[];
  bio: string;
  status: MasterStatus;
  reason: string | null;
  createdOn: string;
}

export interface PurchaseRow {
  id: string;
  userName: string;
  phone: string;
  kind: PurchaseKind;
  planCode: string | null;
  specialistName: string | null;
  /** null — цену компании ещё не назначили. */
  amount: string | null;
  responses: number | null;
  periodDays: number | null;
  comment: string;
  status: PurchaseStatus;
  reason: string | null;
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
  | "request.contacted"
  | "master.approve"
  | "master.decline"
  | "purchase.paid"
  | "purchase.reject"
  | "review.hide";

export type AdminActionTargetType =
  | "user"
  | "category"
  | "order"
  | "verification"
  | "report"
  | "lead"
  | "request"
  | "purchase"
  | "review";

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
  /** Необязательно: бэкенд до этой версии ключей не присылает. */
  requests?: ClientRequestRow[];
  masters?: MasterRow[];
  purchases?: PurchaseRow[];
}

export interface DeskStats {
  ordersToday: number;
  /** Прежний бэкенд ключа не присылает. */
  paidToday?: string;
  openReports: number;
}
