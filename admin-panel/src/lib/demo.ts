import type {
  AdminData,
  DeskStats,
  KycStatus,
  LeadStatus,
  OrderStatus,
  ReportStatus,
  UserStatus,
} from "./types";

/** Срез демо-данных. «Сегодня» зафиксировано, чтобы счётчики не плавали от часа машины. */
export const DEMO_TODAY = "2026-11-30";

export const DEMO_ADMIN = {
  phone: "+992900000001",
  code: "1111",
  name: "Фарзод",
} as const;

export function matchesQuery(parts: Array<string | null | undefined>, query: string): boolean {
  const needle = query.trim().toLowerCase();
  if (!needle) return true;
  return parts
    .filter((part): part is string => Boolean(part))
    .join(" ")
    .toLowerCase()
    .includes(needle);
}

export function matchDemoAdmin(phone: string, code: string): boolean {
  const normalized = phone.replace(/[^\d+]/g, "");
  const withPlus = normalized.startsWith("+") ? normalized : `+${normalized}`;
  return withPlus === DEMO_ADMIN.phone && code.trim() === DEMO_ADMIN.code;
}

export function createDemoData(): AdminData {
  return {
    users: [
      {
        id: "018f5a10-7c2a-7a11-8b01-000000000001",
        name: "Фарзод",
        phone: "+992900000001",
        role: "client",
        status: "active",
        city: "Душанбе",
        verified: false,
        isAdmin: true,
      },
      {
        id: "018f5a10-7c2a-7a11-8b01-000000000002",
        name: "Нигина Рахимова",
        phone: "+992901110011",
        role: "client",
        status: "active",
        city: "Душанбе",
        verified: false,
        isAdmin: false,
      },
      {
        id: "018f5a10-7c2a-7a11-8b01-000000000003",
        name: "Усто Фарид",
        phone: "+992907770221",
        role: "specialist",
        status: "active",
        city: "Душанбе",
        verified: true,
        isAdmin: false,
      },
      {
        id: "018f5a10-7c2a-7a11-8b01-000000000004",
        name: "Усто Джамшед",
        phone: "+992918880334",
        role: "specialist",
        status: "active",
        city: "Худжанд",
        verified: false,
        isAdmin: false,
      },
      {
        id: "018f5a10-7c2a-7a11-8b01-000000000005",
        name: "Саид Каримов",
        phone: "+992915550019",
        role: "client",
        status: "blocked",
        city: "Бохтар",
        verified: false,
        isAdmin: false,
      },
    ],
    categories: [
      {
        id: "018f5a20-7c2a-7a11-8b01-000000000001",
        nameRu: "Сантехника",
        nameTg: "Обкашӣ",
        slug: "santehnika",
        leadPrice: "5.00",
        contactPrice: "10.00",
        active: true,
      },
      {
        id: "018f5a20-7c2a-7a11-8b01-000000000002",
        nameRu: "Кондиционеры",
        nameTg: "Кондитсионерҳо",
        slug: "konditsionery",
        leadPrice: "8.00",
        contactPrice: "12.00",
        active: true,
      },
      {
        id: "018f5a20-7c2a-7a11-8b01-000000000003",
        nameRu: "Клининг",
        nameTg: "Тозакунӣ",
        slug: "klining",
        leadPrice: "3.00",
        contactPrice: "6.00",
        active: true,
      },
      {
        id: "018f5a20-7c2a-7a11-8b01-000000000004",
        nameRu: "Репетиторы",
        nameTg: "Репетиторҳо",
        slug: "repetitory",
        leadPrice: "4.00",
        contactPrice: "8.00",
        active: false,
      },
    ],
    orders: [
      {
        id: "018f5a30-7c2a-7a11-8b01-000000000001",
        title: "Установить кондиционер Gree 12",
        clientName: "Нигина Рахимова",
        category: "Кондиционеры",
        city: "Душанбе",
        status: "published",
        budget: "800.00",
        createdOn: DEMO_TODAY,
      },
      {
        id: "018f5a30-7c2a-7a11-8b01-000000000002",
        title: "Заменить смеситель на кухне",
        clientName: "Нигина Рахимова",
        category: "Сантехника",
        city: "Душанбе",
        status: "in_progress",
        budget: "150.00",
        createdOn: "2026-11-28",
      },
      {
        id: "018f5a30-7c2a-7a11-8b01-000000000003",
        title: "Уборка после ремонта, 103 мкр",
        clientName: "Саид Каримов",
        category: "Клининг",
        city: "Душанбе",
        status: "published",
        budget: null,
        createdOn: DEMO_TODAY,
      },
    ],
    verifications: [
      {
        id: "018f5a40-7c2a-7a11-8b01-000000000001",
        userName: "Усто Джамшед",
        phone: "+992918880334",
        status: "pending",
        submittedOn: DEMO_TODAY,
        reason: null,
      },
      {
        id: "018f5a40-7c2a-7a11-8b01-000000000002",
        userName: "Усто Фарид",
        phone: "+992907770221",
        status: "approved",
        submittedOn: "2026-11-20",
        reason: null,
      },
    ],
    reports: [
      {
        id: "018f5a50-7c2a-7a11-8b01-000000000001",
        target: "Заказ · Уборка после ремонта",
        reason: "spam",
        status: "pending",
        comment: "Повтор одного и того же объявления",
        createdOn: DEMO_TODAY,
      },
      {
        id: "018f5a50-7c2a-7a11-8b01-000000000002",
        target: "Мастер · Усто Фарид",
        reason: "other",
        status: "resolved",
        comment: "Проверили, жалоба не подтвердилась",
        createdOn: "2026-11-18",
      },
    ],
    leads: [
      {
        id: "018f5a60-7c2a-7a11-8b01-000000000001",
        name: "Рустам Иброхим",
        phone: "+992917770441",
        city: "Худжанд",
        category: "Сантехника",
        status: "new",
        createdOn: DEMO_TODAY,
      },
      {
        id: "018f5a60-7c2a-7a11-8b01-000000000002",
        name: "Мадина Саидова",
        phone: "+992902220118",
        city: "Душанбе",
        category: "Клининг",
        status: "contacted",
        createdOn: "2026-11-27",
      },
    ],
    invoices: [
      {
        id: "018f5a70-7c2a-7a11-8b01-000000000001",
        userName: "Усто Фарид",
        provider: "smartpay",
        amount: "50.00",
        status: "paid",
        paidOn: DEMO_TODAY,
      },
      {
        id: "018f5a70-7c2a-7a11-8b01-000000000002",
        userName: "Усто Джамшед",
        provider: "alif",
        amount: "20.00",
        status: "pending",
        paidOn: null,
      },
    ],
    ledger: [
      {
        id: "018f5a80-7c2a-7a11-8b01-000000000001",
        userName: "Усто Фарид",
        type: "welcome_bonus",
        amount: "100.00",
        balanceType: "bonus",
        balanceAfter: "100.00",
        description: "Приветственный бонус за активацию профиля мастера",
        createdOn: "2026-11-20",
      },
      {
        id: "018f5a80-7c2a-7a11-8b01-000000000002",
        userName: "Усто Фарид",
        type: "bid_charge",
        amount: "-5.00",
        balanceType: "bonus",
        balanceAfter: "95.00",
        description: "Отклик на заказ «Заменить смеситель на кухне»",
        createdOn: "2026-11-28",
      },
      {
        id: "018f5a80-7c2a-7a11-8b01-000000000003",
        userName: "Усто Фарид",
        type: "topup",
        amount: "50.00",
        balanceType: "real",
        balanceAfter: "50.00",
        description: "Пополнение баланса через smartpay",
        createdOn: DEMO_TODAY,
      },
    ],
  };
}

export function deskStats(data: AdminData, today = DEMO_TODAY): DeskStats {
  const topups = data.invoices
    .filter((row) => row.status === "paid" && row.paidOn === today)
    .reduce((sum, row) => sum + Number(row.amount), 0);

  return {
    pendingKyc: data.verifications.filter((row) => row.status === "pending").length,
    ordersToday: data.orders.filter(
      (row) => row.status === "published" && row.createdOn === today,
    ).length,
    topupsToday: topups.toFixed(2),
    openReports: data.reports.filter((row) => row.status === "pending").length,
  };
}

export function setUserStatus(data: AdminData, id: string, status: UserStatus): AdminData {
  return {
    ...data,
    users: data.users.map((user) =>
      user.id === id && !user.isAdmin ? { ...user, status } : user,
    ),
  };
}

export function setCategoryActive(data: AdminData, id: string, active: boolean): AdminData {
  return {
    ...data,
    categories: data.categories.map((row) => (row.id === id ? { ...row, active } : row)),
  };
}

export function setOrderStatus(data: AdminData, id: string, status: OrderStatus): AdminData {
  return {
    ...data,
    orders: data.orders.map((row) => {
      if (row.id !== id) return row;
      if (row.status === "completed" || row.status === "cancelled") return row;
      return { ...row, status };
    }),
  };
}

export function decideKyc(
  data: AdminData,
  id: string,
  status: Extract<KycStatus, "approved" | "rejected">,
  reason: string | null,
): AdminData {
  const verification = data.verifications.find((row) => row.id === id);
  if (!verification || verification.status !== "pending") return data;

  return {
    ...data,
    verifications: data.verifications.map((row) =>
      row.id === id ? { ...row, status, reason: status === "rejected" ? reason : null } : row,
    ),
    users: data.users.map((user) =>
      user.phone === verification.phone ? { ...user, verified: status === "approved" } : user,
    ),
  };
}

export function setReportStatus(data: AdminData, id: string, status: ReportStatus): AdminData {
  return {
    ...data,
    reports: data.reports.map((row) =>
      row.id === id && row.status === "pending" ? { ...row, status } : row,
    ),
  };
}

export function setLeadStatus(data: AdminData, id: string, status: LeadStatus): AdminData {
  return {
    ...data,
    leads: data.leads.map((row) =>
      row.id === id && row.status === "new" ? { ...row, status } : row,
    ),
  };
}
