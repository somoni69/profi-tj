import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, describe, expect, it, vi } from "vitest";
import { notify, resetDesk } from "@/lib/store";
import { DeskShell } from "./shell";

const replace = vi.fn();
const router = { replace };

vi.mock("next/navigation", () => ({
  useRouter: () => router,
  usePathname: () => "/",
}));

function stubSession(status: number) {
  vi.stubGlobal("fetch", vi.fn(async () => Response.json({ message: "x" }, { status })));
}

afterEach(() => {
  vi.unstubAllGlobals();
  vi.useRealTimers();
  resetDesk();
  replace.mockReset();
});

describe("DeskShell: проверка сессии", () => {
  it.each([429, 500, 502])("сбой %i не выбрасывает на вход", async (status) => {
    stubSession(status);
    render(<DeskShell>раздел</DeskShell>);

    expect(await screen.findByRole("heading", { name: "Сервер недоступен" })).toBeInTheDocument();
    expect(replace).not.toHaveBeenCalled();
  });

  it("запрашивает стол, не дожидаясь ответа о сессии", () => {
    const fetchMock = vi.fn(() => new Promise<Response>(() => {}));
    vi.stubGlobal("fetch", fetchMock);
    render(<DeskShell>раздел</DeskShell>);

    expect(fetchMock.mock.calls.map((call) => (call as unknown[])[0])).toEqual(["/api/desk", "/api/session"]);
  });

  it("без сессии уводит на вход", async () => {
    stubSession(401);
    render(<DeskShell>раздел</DeskShell>);

    await waitFor(() => expect(replace).toHaveBeenCalledWith("/login"));
  });
});

describe("DeskShell: свежесть данных", () => {
  const desk = {
    role: "admin", stats: { pendingKyc: 0, ordersToday: 0, topupsToday: "0.00", openReports: 0 },
    users: [], categories: [], orders: [], verifications: [], reports: [], leads: [], invoices: [], ledger: [],
  };

  /** Управляемый стол: код ответа меняется по ходу теста. */
  function stubDesk() {
    const state = { code: 200, calls: 0 };
    vi.stubGlobal("fetch", vi.fn(async (url: string) => {
      if (url === "/api/session") return Response.json({ data: { name: "Оператор", phone: null, role: "admin" } });
      state.calls += 1;
      return Response.json(state.code === 200 ? { data: desk } : { message: "Server Error" }, { status: state.code });
    }));
    return state;
  }

  it("при возврате на вкладку обновляет старые данные", async () => {
    vi.useFakeTimers({ toFake: ["Date"] });
    const state = stubDesk();
    render(<DeskShell>раздел</DeskShell>);
    await screen.findByRole("button", { name: /Обновить данные, загружены в \d\d:\d\d/ });
    expect(state.calls).toBe(1);

    fireEvent(document, new Event("visibilitychange"));
    expect(state.calls).toBe(1);

    vi.setSystemTime(Date.now() + 61_000);
    fireEvent(document, new Event("visibilitychange"));
    await waitFor(() => expect(state.calls).toBe(2));
  });

  it("неудачное обновление говорит, на какое время данные, и не прячет раздел", async () => {
    const state = stubDesk();
    render(<DeskShell>раздел</DeskShell>);
    const refresh = await screen.findByRole("button", { name: /Обновить данные/ });
    state.code = 500;

    await userEvent.click(refresh);

    expect(await screen.findByRole("alert")).toHaveTextContent(/Список не обновился. Показаны данные на \d\d:\d\d/);
    expect(screen.getByText("раздел")).toBeInTheDocument();

    state.code = 200;
    await userEvent.click(screen.getByRole("button", { name: "Повторить" }));
    await waitFor(() => expect(screen.queryByRole("alert")).not.toBeInTheDocument());
  });

  it("ответ на действие закреплён у верхнего края", async () => {
    stubDesk();
    render(<DeskShell>раздел</DeskShell>);
    await screen.findByRole("button", { name: /Обновить данные/ });

    notify({ text: "Жалоба уже обработана.", tone: "error" });

    expect((await screen.findByRole("alert")).parentElement).toHaveClass("sticky");
  });
});
