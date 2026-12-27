import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, describe, expect, it, vi } from "vitest";
import { loadDesk, resetDesk } from "@/lib/store";
import { RequestsView } from "./requests-view";

const row = (id: string, description: string) => ({
  id, description, phone: "+992900000001", city: "Душанбе", category: "Сантехники", status: "contacted", createdOn: "2026-12-28",
});

/** `requests` необязателен: старый бэкенд ключ не присылает. */
function stub(requests?: unknown[]) {
  const mock = vi.fn(async (url: RequestInfo | URL) =>
    String(url).startsWith("/api/desk/requests")
      ? Response.json({ data: [row("r9", "Старый бойлер")], meta: { last_page: 1, total: 1 } })
      : Response.json({
          data: {
            role: "admin",
            stats: { pendingKyc: 0, ordersToday: 0, topupsToday: "0.00", openReports: 0 },
            users: [], categories: [], orders: [], verifications: [], reports: [], leads: [], invoices: [], ledger: [],
            ...(requests ? { requests } : {}),
            totals: { requests: 51 },
          },
        }),
  );
  vi.stubGlobal("fetch", mock);
  return mock;
}

const searches = (mock: ReturnType<typeof stub>) =>
  mock.mock.calls.map(([url]) => String(url)).filter((url) => url.startsWith("/api/desk/requests"));

afterEach(() => {
  vi.unstubAllGlobals();
  resetDesk();
});

describe("RequestsView: поиск по всей базе", () => {
  it("находит заявку, которой нет среди последних строк", async () => {
    stub([row("r1", "Свежая люстра")]);
    await loadDesk();
    render(<RequestsView />);
    expect(screen.getByText("Стр. 1 из 2")).toBeInTheDocument();

    await userEvent.type(screen.getByRole("searchbox"), "бойлер");

    expect(await screen.findByText("Старый бойлер")).toBeInTheDocument();
    expect(screen.queryByText("Свежая люстра")).not.toBeInTheDocument();
  });

  it("без ключа requests не зацикливает запросы", async () => {
    const mock = stub();
    await loadDesk();
    render(<RequestsView />);

    await userEvent.type(screen.getByRole("searchbox"), "бойлер");
    await screen.findByText("Старый бойлер");
    await new Promise((resolve) => setTimeout(resolve, 700));

    expect(searches(mock)).toHaveLength(1);
  });
});
