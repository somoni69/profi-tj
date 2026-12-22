import { render, screen, waitFor } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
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
  replace.mockReset();
});

describe("DeskShell: проверка сессии", () => {
  it.each([429, 500, 502])("сбой %i не выбрасывает на вход", async (status) => {
    stubSession(status);
    render(<DeskShell>раздел</DeskShell>);

    expect(await screen.findByRole("heading", { name: "Сервер недоступен" })).toBeInTheDocument();
    expect(replace).not.toHaveBeenCalled();
  });

  it("без сессии уводит на вход", async () => {
    stubSession(401);
    render(<DeskShell>раздел</DeskShell>);

    await waitFor(() => expect(replace).toHaveBeenCalledWith("/login"));
  });
});
