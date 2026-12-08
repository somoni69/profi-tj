import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, describe, expect, it, vi } from "vitest";
import { LoginForm } from "./login-form";

vi.mock("next/navigation", () => ({
  useRouter: () => ({ replace: vi.fn() }),
}));

function jsonResponse(body: unknown, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

afterEach(() => {
  vi.unstubAllGlobals();
  window.sessionStorage.clear();
});

describe("LoginForm", () => {
  it("shows a server error and does not keep a session in the browser", async () => {
    const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
      const url = String(input);
      const method = init?.method ?? "GET";
      if (url.endsWith("/api/session") && method === "GET") {
        return jsonResponse({ message: "Нужна авторизация." }, 401);
      }
      return jsonResponse({ message: "Неверный номер или код." }, 422);
    });
    vi.stubGlobal("fetch", fetchMock);

    const user = userEvent.setup();
    render(<LoginForm />);
    await user.type(screen.getByLabelText("Телефон"), "+992900000099");
    await user.type(screen.getByLabelText("Код из 4 цифр"), "0000");
    await user.click(screen.getByRole("button", { name: "Войти" }));

    const alert = await screen.findByRole("alert");
    expect(alert).toHaveTextContent("Неверный номер или код");
    expect(alert.textContent).not.toContain("1111");
    expect(window.sessionStorage.getItem("profi-admin-session")).toBeNull();
    expect(document.body.textContent).not.toContain("1111");
  });
});
