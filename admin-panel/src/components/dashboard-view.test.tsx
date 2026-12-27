import { render, screen, within } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { loadDesk, resetDesk } from "@/lib/store";
import { DashboardView } from "./dashboard-view";

async function load(role: "admin" | "moderator") {
  const lead = (id: string) => ({ id, name: `Лид ${id}`, phone: "", city: "", category: "", status: "new", createdOn: "2026-12-23" });
  const data = {
    role,
    stats: { pendingKyc: 1, ordersToday: 2, topupsToday: "50.00", openReports: 0 },
    users: [],
    categories: [],
    orders: [],
    verifications: [
      { id: "v1", userName: "Фаррух", phone: "", status: "pending", submittedOn: "2026-12-22", reason: null },
      { id: "v2", userName: "Уже проверен", phone: "", status: "approved", submittedOn: "2026-12-01", reason: null },
    ],
    reports: [],
    leads: [lead("1"), lead("2")],
    requests: [{ id: "r1", phone: "+992901234567", description: "Течёт кран", city: "Душанбе", category: "Сантехники", status: "new", createdOn: "2026-12-23" }],
    invoices: [],
    ledger: [],
    totals: { leads: 70 },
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
    const passports = screen.getByRole("region", { name: "Паспорта" });
    expect(within(passports).getByText("Фаррух")).toBeInTheDocument();
    expect(within(passports).queryByText("Уже проверен")).not.toBeInTheDocument();
    expect(within(screen.getByRole("region", { name: "Лиды" })).getByText("2+")).toBeInTheDocument();
  });

  it("модератору оставляет только жалобы и заказы", async () => {
    await load("moderator");
    render(<DashboardView />);

    expect(screen.getByRole("region", { name: "Жалобы" })).toBeInTheDocument();
    expect(screen.queryByRole("region", { name: "Паспорта" })).not.toBeInTheDocument();
    expect(screen.queryByRole("region", { name: "Заявки клиентов" })).not.toBeInTheDocument();
    expect(screen.queryByText("Пополнения")).not.toBeInTheDocument();
  });
});
