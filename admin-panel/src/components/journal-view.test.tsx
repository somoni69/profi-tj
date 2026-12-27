import { render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, describe, expect, it, vi } from "vitest";
import { JournalView } from "./journal-view";
import { loadDesk, resetDesk } from "@/lib/store";

const EMPTY_DESK = {
  users: [],
  categories: [],
  orders: [],
  verifications: [],
  reports: [],
  leads: [],
  invoices: [],
  ledger: [],
};

const ROW = {
  id: "a1",
  actor_id: "018f5a10-7c2a-7a11-8b01-000000000001",
  actor_name: "Далер",
  action: "user.block",
  target_type: "user",
  target_id: "b2",
  meta: { reason: "спам" },
  created_at: "2026-12-18T10:16:00+05:00",
};

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function deskPayload(role: "admin" | "moderator") {
  return {
    data: {
      role,
      stats: { pendingKyc: 0, ordersToday: 0, topupsToday: "0.00", openReports: 0 },
      ...EMPTY_DESK,
    },
  };
}

function journalPayload(rows: unknown[], lastPage = 1) {
  return {
    data: rows,
    links: {},
    meta: { current_page: 1, last_page: lastPage, per_page: 20, total: rows.length },
  };
}

function stubFetch(
  role: "admin" | "moderator",
  journal: () => Response,
): ReturnType<typeof vi.fn> {
  const fetchMock = vi.fn(async (input: RequestInfo | URL) => {
    const url = String(input);
    if (url.startsWith("/api/desk")) return jsonResponse(deskPayload(role), 200);
    if (url.startsWith("/api/journal")) return journal();
    return jsonResponse({ message: "Не найдено." }, 404);
  });
  vi.stubGlobal("fetch", fetchMock);
  return fetchMock;
}

function journalCalls(fetchMock: ReturnType<typeof vi.fn>): string[] {
  return fetchMock.mock.calls
    .map(([input]) => String(input))
    .filter((url) => url.startsWith("/api/journal"));
}

afterEach(() => {
  vi.unstubAllGlobals();
  resetDesk();
});

describe("JournalView", () => {
  it("модератору показывает «нет доступа» и не грузит журнал", async () => {
    const fetchMock = stubFetch("moderator", () => jsonResponse(journalPayload([ROW]), 200));
    await loadDesk();

    render(<JournalView />);

    expect(await screen.findByText("Нет доступа")).toBeInTheDocument();
    expect(screen.getByText("Журнал действий доступен только администраторам.")).toBeInTheDocument();
    expect(journalCalls(fetchMock)).toHaveLength(0);
  });

  it("администратору показывает строки с русскими подписями", async () => {
    stubFetch("admin", () => jsonResponse(journalPayload([ROW]), 200));
    await loadDesk();

    render(<JournalView />);

    const table = await screen.findByRole("table");
    expect(within(table).getByText("Блокировка пользователя")).toBeInTheDocument();
    expect(within(table).getByText("Далер")).toBeInTheDocument();
    expect(within(table).getByText("Пользователь")).toBeInTheDocument();
    expect(within(table).getByText("причина: спам")).toBeInTheDocument();
    expect(within(table).getByText("18.12.2026, 10:16")).toBeInTheDocument();
  });

  it("пустой журнал показывает пустое состояние", async () => {
    stubFetch("admin", () => jsonResponse(journalPayload([]), 200));
    await loadDesk();

    render(<JournalView />);

    expect(await screen.findByText("Записей пока нет")).toBeInTheDocument();
  });

  it("пагинация запрашивает следующую страницу и блокирует «Назад» на первой", async () => {
    const fetchMock = stubFetch("admin", () => jsonResponse(journalPayload([ROW], 3)));
    await loadDesk();

    const user = userEvent.setup();
    render(<JournalView />);

    const back = await screen.findByRole("button", { name: "Предыдущая страница" });
    const forward = screen.getByRole("button", { name: "Следующая страница" });
    expect(back).toBeDisabled();

    await user.click(forward);

    await waitFor(() => expect(journalCalls(fetchMock).some((url) => url.includes("page=2"))).toBe(true));
  });

  it("ошибка загрузки даёт сообщение и повторяется по кнопке", async () => {
    let attempt = 0;
    const fetchMock = stubFetch("admin", () => {
      attempt += 1;
      return attempt === 1
        ? jsonResponse({ message: "Журнал недоступен." }, 500)
        : jsonResponse(journalPayload([ROW]), 200);
    });
    await loadDesk();

    const user = userEvent.setup();
    render(<JournalView />);

    expect(await screen.findByText("Журнал недоступен.")).toBeInTheDocument();
    await user.click(screen.getByRole("button", { name: "Повторить" }));

    const table = await screen.findByRole("table");
    expect(within(table).getByText("Блокировка пользователя")).toBeInTheDocument();
    expect(journalCalls(fetchMock).length).toBeGreaterThanOrEqual(2);
  });

  it("недописанный ID администратора не шлёт повторных запросов", async () => {
    const fetchMock = stubFetch("admin", () => jsonResponse(journalPayload([ROW]), 200));
    await loadDesk();

    const user = userEvent.setup();
    render(<JournalView />);
    await screen.findByRole("table");

    await user.type(screen.getByLabelText("ID администратора"), "018f5a10");

    expect(journalCalls(fetchMock)).toHaveLength(1);
  });
});
