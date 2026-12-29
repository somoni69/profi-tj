import { act, render, screen } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { loadDesk, resetDesk } from "@/lib/store";
import { DashboardView } from "./dashboard-view";
import { PurchasesView } from "./purchases-view";

const TEXT = /Оплата выключена: на Railway в api-core не задана\s+PAYMENT_DETAILS/;
let payments: () => Response | Promise<Response>;
let asked = 0;

async function load(role: "admin" | "moderator") {
  asked = 0;
  vi.stubGlobal("fetch", vi.fn(async (url: string) => {
    if (url === "/api/payments") {
      asked += 1;
      return payments();
    }
    return Response.json({
      data: {
        role, stats: { ordersToday: 0, openReports: 0 },
        users: [], categories: [], orders: [], verifications: [], reports: [], leads: [], masters: [], purchases: [],
      },
    });
  }));
  await loadDesk();
}

const notice = () => screen.queryByText((_text, node) => node?.tagName === "P" && TEXT.test(node.textContent ?? ""));
const settle = () => act(async () => { await new Promise((resolve) => setTimeout(resolve, 20)); });
const state = (paymentsEnabled: unknown) => () => Response.json({ data: { paymentsEnabled } });

afterEach(() => {
  vi.unstubAllGlobals();
  resetDesk();
});

describe("плашка «Оплата выключена»", () => {
  it.each([["Обзор", <DashboardView key="1" />], ["Оплаты", <PurchasesView key="2" />]])("видна администратору: %s", async (_name, view) => {
    payments = state(false);
    await load("admin");
    render(view);
    await settle();
    expect(notice()).toBeInTheDocument();
  });

  it("модератору не показывается, и запрос не уходит", async () => {
    payments = state(false);
    await load("moderator");
    render(<DashboardView />);
    await settle();
    expect(notice()).not.toBeInTheDocument();
    expect(asked).toBe(0);
  });

  it.each([
    ["оплата включена", state(true)],
    ["сбой сервера", () => Response.json({ message: "x" }, { status: 502 })],
    ["ответ без ключа", () => Response.json({ data: {} })],
    ["не JSON", () => new Response("<html>")],
    ["нет сети", () => Promise.reject(new TypeError("network"))],
  ])("%s: тревоги нет", async (_name, answer) => {
    payments = answer;
    await load("admin");
    render(<DashboardView />);
    await settle();
    expect(asked).toBe(1);
    expect(notice()).not.toBeInTheDocument();
  });

  it("уходит после обновления данных, когда оплату включили", async () => {
    payments = state(false);
    await load("admin");
    render(<PurchasesView />);
    await settle();
    expect(notice()).toBeInTheDocument();

    payments = state(true);
    await act(() => loadDesk());
    await settle();
    expect(notice()).not.toBeInTheDocument();
  });
});
