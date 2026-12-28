import { render, screen, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactElement } from "react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { loadDesk, resetDesk } from "@/lib/store";
import { CategoriesView } from "./categories-view";
import { LeadsView } from "./leads-view";
import { OrdersView } from "./orders-view";
import { ReportsView } from "./reports-view";
import { RequestsView } from "./requests-view";
import { UsersView } from "./users-view";
import { VerificationsView } from "./verifications-view";

const PHONE = "+992900000001";
const rows = {
  users: [{ id: "u1", name: "", phone: PHONE, role: "client", status: "active", city: "Душанбе", verified: false, isAdmin: false, panel: false }],
  categories: [{ id: "c1", nameRu: "Сантехника", nameTg: "Сантехника", slug: "plumbing", leadPrice: "5.00", contactPrice: "10.00", active: true }],
  orders: [{ id: "o1", title: "Кран", clientName: "Мехрона", category: "Сантехника", city: "Душанбе", status: "published", budget: null, createdOn: "2026-12-28" }],
  verifications: [{ id: "v1", userName: "Фаррух", phone: PHONE, status: "pending", submittedOn: "2026-12-28", reason: null }],
  reports: [{ id: "p1", target: "Мастер Образцов", reason: "fraud", status: "pending", comment: "Просит предоплату", createdOn: "2026-12-28" }],
  leads: [{ id: "l1", name: "Рустам", phone: PHONE, city: "dushanbe", category: "plumbing", status: "new", createdOn: "2026-12-28" }],
  requests: [{ id: "r1", phone: PHONE, description: "Течёт кран", city: "Душанбе", category: "Сантехника", status: "new", createdOn: "2026-12-28" }],
};

let search: () => Response | Promise<Response>;
let role: "admin" | "moderator";
let calls: string[];
const confirm = vi.fn((question: string) => question.length > 0);

beforeEach(async () => {
  role = "admin";
  calls = [];
  search = () => Response.json({ message: "Server Error" }, { status: 500 });
  confirm.mockReset().mockReturnValue(true);
  vi.stubGlobal("confirm", confirm);
  vi.stubGlobal("fetch", vi.fn(async (url: string, init?: RequestInit) => {
    if (init?.method === "POST" || init?.method === "PATCH") {
      calls.push(`${init.method} ${url} ${String(init.body)}`);
      return Response.json({ data: { ok: true } });
    }
    if (url.startsWith("/api/desk/")) return search();
    return Response.json({
      data: {
        role,
        stats: { pendingKyc: 1, ordersToday: 1, topupsToday: "0.00", openReports: 1 },
        ...rows, invoices: [], ledger: [],
        totals: { reports: 120 },
      },
    });
  }));
  await loadDesk();
});

afterEach(() => {
  vi.unstubAllGlobals();
  resetDesk();
});

describe("действия, которые нельзя вернуть, спрашивают подтверждение", () => {
  const cases: Array<[string, ReactElement, string, string, string]> = [
    ["решить жалобу", <ReportsView key="1" />, "Решить", "Мастер Образцов", "POST /api/desk/reports/p1/resolve {}"],
    ["отклонить жалобу", <ReportsView key="2" />, "Отклонить", "Мастер Образцов", "POST /api/desk/reports/p1/dismiss {}"],
    ["отметить заявку", <RequestsView key="3" />, "Связались", PHONE, "POST /api/desk/requests/r1/contacted {}"],
    ["отметить лид", <LeadsView key="4" />, "Связались", "Рустам", "POST /api/desk/leads/l1/contacted {}"],
    ["скрыть категорию", <CategoriesView key="5" />, "Скрыть", "Сантехника", 'PATCH /api/desk/categories/c1 {"active":false}'],
    ["отменить заказ", <OrdersView key="6" />, "Отменить", "Мехрона", "POST /api/desk/orders/o1/cancel {}"],
    ["заблокировать безымянного", <UsersView key="7" />, "Заблокировать", PHONE, "POST /api/desk/users/u1/block {}"],
  ];

  it.each(cases)("%s", async (_name, view, button, subject, request) => {
    render(view);
    confirm.mockReturnValue(false);
    await userEvent.click(screen.getByRole("button", { name: button }));
    expect(confirm.mock.calls[0][0]).toContain(subject);
    expect(calls).toEqual([]);

    confirm.mockReturnValue(true);
    await userEvent.click(screen.getByRole("button", { name: button }));
    expect(calls).toEqual([request]);
  });
});

describe("списки не вводят в заблуждение", () => {
  it("сбой второй страницы не выдаётся за «Жалоб нет»", async () => {
    render(<ReportsView />);
    await userEvent.click(screen.getByRole("button", { name: "Следующая страница" }));

    expect(await screen.findByRole("alert")).toHaveTextContent("Не удалось загрузить страницу 2.");
    expect(screen.getByText("Строки не загрузились.")).toBeInTheDocument();
    expect(screen.queryByText("Жалоб нет.")).not.toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Предыдущая страница" })).toBeEnabled();
  });

  it("со страницы, которой больше нет, можно вернуться", async () => {
    search = () => Response.json({ data: [], meta: { last_page: 1, total: 50 } });
    render(<ReportsView />);
    await userEvent.click(screen.getByRole("button", { name: "Следующая страница" }));

    expect(await screen.findByText("На этой странице строк больше нет.")).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Предыдущая страница" })).toBeEnabled();
  });

  it("пока найденная строка не обновилась после действия, нажать её снова нельзя", async () => {
    search = () => Response.json({ data: rows.reports, meta: { last_page: 1, total: 1 } });
    render(<ReportsView />);
    await userEvent.type(screen.getByRole("searchbox"), "предоплату");
    await vi.waitFor(() => expect(screen.queryByText("Ищем по всей базе…")).not.toBeInTheDocument());

    let answer: (response: Response) => void = () => {};
    search = () => new Promise<Response>((resolve) => { answer = resolve; });
    await userEvent.click(screen.getByRole("button", { name: "Решить" }));
    // Стол уже перезагружен, а ответ поиска ещё в пути: строка на экране старая.
    await new Promise((resolve) => setTimeout(resolve, 400));
    expect(screen.getByRole("button", { name: "Решить" })).toBeDisabled();

    answer(Response.json({ data: [{ ...rows.reports[0], status: "resolved" }], meta: { last_page: 1, total: 1 } }));
    expect(await screen.findByText("Решена")).toBeInTheDocument();
    expect(calls).toHaveLength(1);
  });
});

describe("проверка паспорта", () => {
  it("без причины не отклоняет и объясняет это программе чтения", async () => {
    render(<VerificationsView />);
    await userEvent.click(screen.getByRole("button", { name: "Отклонить" }));

    expect(screen.getByRole("alert")).toHaveTextContent("Напишите причину отказа.");
    expect(screen.getByRole("textbox", { name: "Причина отказа" })).toHaveAccessibleDescription("Напишите причину отказа.");
    expect(calls).toEqual([]);
  });

  it("набранная причина переживает неудачное обновление стола", async () => {
    render(<VerificationsView />);
    await userEvent.type(screen.getByRole("textbox", { name: "Причина отказа" }), "Фото размыто");
    vi.stubGlobal("fetch", vi.fn(async () => Response.json({}, { status: 500 })));

    await loadDesk();

    expect(screen.getByRole("textbox", { name: "Причина отказа" })).toHaveValue("Фото размыто");
  });
});

describe("телефон", () => {
  it("мастеру и лиду можно позвонить одним касанием", () => {
    const { unmount } = render(<LeadsView />);
    expect(screen.getByRole("link", { name: PHONE })).toHaveAttribute("href", `tel:${PHONE}`);
    unmount();
    render(<VerificationsView />);
    expect(screen.getByRole("link", { name: PHONE })).toHaveAttribute("href", `tel:${PHONE}`);
  });

  it("модератор не видит кнопок и телефонов в жалобах и заказах", async () => {
    role = "moderator";
    await loadDesk();
    render(<><ReportsView /><OrdersView /></>);

    for (const table of screen.getAllByRole("table")) {
      expect(within(table).queryByRole("button")).not.toBeInTheDocument();
      expect(within(table).queryByRole("link")).not.toBeInTheDocument();
    }
  });
});
