import { render, screen, within } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { loadDesk, resetDesk } from "@/lib/store";
import { DashboardView } from "./dashboard-view";

async function load(role: "admin" | "moderator", totals: Partial<Record<string, number>> = { leads: 70 }) {
  const lead = (id: string) => ({ id, name: `Лид ${id}`, phone: "", city: "", category: "", status: "new", createdOn: "2026-12-23" });
  const data = {
    role,
    stats: { pendingKyc: 1, ordersToday: 2, openReports: 0 },
    users: [],
    categories: [],
    orders: [],
    verifications: [
      { id: "v1", userName: "Фаррух", phone: "", status: "pending", submittedOn: "2026-12-22", reason: null },
    ],
    reports: [],
    leads: [lead("1"), lead("2")],
    requests: [{ id: "r1", phone: "+992901234567", description: "Течёт кран", city: "Душанбе", category: "Сантехники", status: "new", createdOn: "2026-12-23" }],
    masters: [],
    totals,
  };
  vi.stubGlobal("fetch", vi.fn(async () => Response.json({ data })));
  await loadDesk();
}

afterEach(() => {
  vi.unstubAllGlobals();
  resetDesk();
});

describe("DashboardView", () => {
  it("показывает очереди администратору и не выдаёт обрезанный список лидов за полный", async () => {
    await load("admin");
    render(<DashboardView />);

    expect(within(screen.getByRole("region", { name: "Заявки клиентов" })).getByText("Течёт кран")).toBeInTheDocument();
    // Прежний бэкенд ещё шлёт pendingKyc и заявки pending: очереди из них больше нет.
    expect(screen.queryByRole("region", { name: "Проверка" })).not.toBeInTheDocument();
    expect(screen.queryByText("Фаррух")).not.toBeInTheDocument();
    expect(within(screen.getByRole("region", { name: "Лиды" })).getByText("2+")).toBeInTheDocument();
    expect(screen.queryByRole("region", { name: "Оплаты" })).not.toBeInTheDocument();
  });

  it("модератору оставляет только жалобы и заказы", async () => {
    await load("moderator");
    render(<DashboardView />);

    expect(screen.getByRole("region", { name: "Жалобы" })).toBeInTheDocument();
    expect(screen.queryByRole("region", { name: "Проверка" })).not.toBeInTheDocument();
    expect(screen.queryByRole("region", { name: "Заявки клиентов" })).not.toBeInTheDocument();
    expect(screen.queryByText("Пополнения")).not.toBeInTheDocument();
  });

  it("показывает показатели из totals без лишних карточек при отсутствии ключей", async () => {
    await load("admin", { leads: 70, orders: 14, masters: 9, users: 42 });
    const { unmount } = render(<DashboardView />);

    expect(screen.getByRole("link", { name: /Заказов сегодня\s*2/ })).toHaveAttribute("href", "/orders");
    expect(screen.getByRole("link", { name: /Всего заказов\s*14/ })).toHaveAttribute("href", "/orders");
    expect(screen.getByRole("link", { name: /Анкет мастеров\s*9/ })).toHaveAttribute("href", "/masters");
    expect(screen.getByRole("link", { name: /Пользователей\s*42/ })).toHaveAttribute("href", "/users");
    unmount();

    await load("moderator", { orders: 14, masters: 9, users: 42 });
    const { unmount: unmountModerator } = render(<DashboardView />);
    expect(screen.getByRole("link", { name: /Всего заказов\s*14/ })).toBeInTheDocument();
    expect(screen.getByRole("link", { name: /Анкет мастеров\s*9/ })).toBeInTheDocument();
    expect(screen.queryByText("Пользователей")).not.toBeInTheDocument();
    unmountModerator();

    await load("admin", { leads: 70 });
    render(<DashboardView />);
    expect(screen.getByRole("link", { name: /Заказов сегодня\s*2/ })).toBeInTheDocument();
    expect(screen.queryByText("Всего заказов")).not.toBeInTheDocument();
    expect(screen.queryByText("Анкет мастеров")).not.toBeInTheDocument();
    expect(screen.queryByText("Пользователей")).not.toBeInTheDocument();
  });
});
