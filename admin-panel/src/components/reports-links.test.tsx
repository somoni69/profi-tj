import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, describe, expect, it, vi } from "vitest";
import { loadDesk, resetDesk } from "@/lib/store";
import { OrdersView } from "./orders-view";
import { ReportsView } from "./reports-view";
import { UsersView } from "./users-view";

const nav = vi.hoisted(() => ({ search: "" }));
vi.mock("next/navigation", () => ({ useSearchParams: () => new URLSearchParams(nav.search) }));

const user = (id: string, name: string) => ({
  id, name, phone: "+992900000001", role: "client", status: "active", city: "", verified: false, isAdmin: false, panel: false,
});
const report = { id: "p1", target: "Далер & Ко", reason: "fraud", status: "pending", comment: "", createdOn: "2026-12-28" };
const master = {
  id: "u1", name: "Далер & Ко", phone: "", city: "", services: [], experienceYears: 0, bio: "", status: "approved", reason: null, createdOn: "",
};
const requests: string[] = [];

async function load(role: "admin" | "moderator", rows: object) {
  vi.stubGlobal("fetch", vi.fn(async (url: string) => {
    requests.push(url);
    if (url.startsWith("/api/desk/users?")) {
      return Response.json({ data: [user("u8", "Далер"), user("u9", "Далер")], meta: { last_page: 1, total: 2 } });
    }
    return Response.json({
      data: {
        role, stats: { ordersToday: 0, openReports: 1 },
        users: [], categories: [], orders: [], verifications: [], reports: [], leads: [], masters: [], ...rows,
      },
    });
  }));
  await loadDesk();
}

const links = () => screen.queryAllByRole("link").map((link) => [link.textContent, link.getAttribute("href")]);

afterEach(() => {
  vi.unstubAllGlobals();
  resetDesk();
  nav.search = "";
  requests.length = 0;
});

describe("переход из жалобы", () => {
  const onUser = { ...report, targetType: "user", targetId: "u1", targetUserId: "u1" };
  const onOrder = { ...report, target: "Кран", targetType: "order", targetId: "o1", targetUserId: "u2" };
  const onReview = { ...report, target: "Отзыв: грубость", targetType: "review", targetId: "r1", targetUserId: "u2" };

  it("администратора ведёт к человеку и к его анкете", async () => {
    await load("admin", { reports: [onUser], masters: [master] });
    render(<ReportsView />);
    const q = "q=u1&id=u1";
    expect(links()).toEqual([["Открыть пользователя", `/users?${q}`], ["Открыть анкету мастера", `/masters?${q}`]]);
  });

  it("модератору не показывает ссылок в закрытые разделы", async () => {
    await load("moderator", { reports: [onUser, { ...onOrder, id: "p2" }], masters: [master], users: [user("u2", "Мехрона")] });
    render(<ReportsView />);
    expect(links().map(([label]) => label)).toEqual(["Открыть анкету мастера", "Открыть заказ"]);
    expect(links().some(([, href]) => href?.startsWith("/users"))).toBe(false);
  });

  it("из жалобы на заказ ведёт к заказу и к клиенту", async () => {
    await load("admin", { reports: [onOrder] });
    render(<ReportsView />);
    expect(links()).toEqual([
      ["Открыть заказ", `/orders?${new URLSearchParams({ q: "o1", id: "o1" })}`],
      ["Открыть клиента", `/users?${new URLSearchParams({ q: "u2", id: "u2" })}`],
    ]);
  });

  it("ведёт к автору отзыва и к человеку без имени", async () => {
    await load("admin", { reports: [onReview, { ...onUser, id: "p2", target: "Пользователь" }] });
    render(<ReportsView />);
    expect(links()).toEqual([
      ["Открыть автора отзыва", "/users?q=u2&id=u2"],
      ["Открыть пользователя", "/users?q=u1&id=u1"],
    ]);
  });

  it.each([
    ["прежний бэкенд", report],
    ["объект удалён", { ...onOrder, target: "Объект удалён", targetUserId: null }],
    ["незнакомый объект", { ...report, targetType: "chat", targetId: "c1", targetUserId: null }],
  ])("%s: ссылок нет, строка на месте", async (_name, row) => {
    await load("admin", { reports: [row] });
    render(<ReportsView />);
    expect(links()).toEqual([]);
    expect(screen.getByText(row.target)).toBeInTheDocument();
  });
});

describe("раздел, открытый по ссылке", () => {
  it("сразу ищет по запросу из ссылки и отмечает нужную строку", async () => {
    nav.search = new URLSearchParams({ q: "Далер", id: "u9" }).toString();
    await load("admin", {});
    render(<UsersView />);
    expect(screen.getByRole("searchbox")).toHaveValue("Далер");

    const mark = await screen.findByText("Из жалобы");
    expect(mark.closest("tr")).toBe(screen.getAllByRole("row")[2]);
    expect(requests).toContain(`/api/desk/users?${new URLSearchParams({ page: "1", q: "Далер" })}`);
  });

  it("запрос из ссылки можно стереть, а пункт меню его сбрасывает", async () => {
    nav.search = new URLSearchParams({ q: "Кран", id: "o1" }).toString();
    await load("admin", {});
    const { rerender } = render(<OrdersView />);
    await userEvent.clear(screen.getByRole("searchbox"));
    expect(screen.getByRole("searchbox")).toHaveValue("");

    await userEvent.type(screen.getByRole("searchbox"), "Дверь");
    nav.search = "";
    rerender(<OrdersView />);
    expect(screen.getByRole("searchbox")).toHaveValue("");
  });
});
