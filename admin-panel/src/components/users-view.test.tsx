import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, describe, expect, it, vi } from "vitest";
import { loadDesk, resetDesk } from "@/lib/store";
import { UsersView } from "./users-view";

const user = (id: string, name: string) => ({
  id, name, phone: "+992900000001", role: "client", status: "active", city: "Душанбе", verified: false, isAdmin: false, panel: false,
});

function stub(search: () => Response) {
  const mock = vi.fn(async (url: RequestInfo | URL) =>
    String(url).startsWith("/api/desk/users")
      ? search()
      : Response.json({
          data: {
            role: "admin",
            stats: { pendingKyc: 0, ordersToday: 0, topupsToday: "0.00", openReports: 0 },
            users: [user("u1", "Свежий")],
            categories: [], orders: [], verifications: [], reports: [], leads: [], invoices: [], ledger: [],
            totals: { users: 120 },
          },
        }),
  );
  vi.stubGlobal("fetch", mock);
  return mock;
}

afterEach(() => {
  vi.unstubAllGlobals();
  resetDesk();
});

describe("UsersView: поиск по всей базе", () => {
  it("находит на сервере пользователя, которого нет среди последних строк", async () => {
    const mock = stub(() => Response.json({ data: [user("u9", "Старый")], meta: { last_page: 1, total: 1 } }));
    await loadDesk();
    render(<UsersView />);
    expect(screen.getByText("Свежий")).toBeInTheDocument();
    expect(screen.getByText("Стр. 1 из 3")).toBeInTheDocument();

    await userEvent.type(screen.getByRole("searchbox"), "Старый");

    expect(await screen.findByText("Старый")).toBeInTheDocument();
    expect(screen.queryByText("Свежий")).not.toBeInTheDocument();
    const urls = mock.mock.calls.map(([url]) => String(url)).filter((url) => url.startsWith("/api/desk/users"));
    expect(new URL(urls.at(-1)!, "http://panel.test").searchParams.get("q")).toBe("Старый");
  });

  it("при сбое поиска говорит об этом, а не «никого не нашли»", async () => {
    stub(() => Response.json({ message: "boom" }, { status: 500 }));
    await loadDesk();
    render(<UsersView />);

    await userEvent.type(screen.getByRole("searchbox"), "Свеж");

    expect(await screen.findByRole("alert")).toHaveTextContent("Поиск по всей базе не сработал");
    expect(screen.getByText("Свежий")).toBeInTheDocument();
  });
});
