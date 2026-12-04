import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it, vi } from "vitest";
import { LoginForm } from "./login-form";

vi.mock("next/navigation", () => ({
  useRouter: () => ({ replace: vi.fn() }),
}));

describe("LoginForm", () => {
  it("shows an error for a wrong code without exposing the demo access code", async () => {
    const user = userEvent.setup();
    render(<LoginForm />);
    await user.type(screen.getByLabelText("Код из 4 цифр"), "0000");
    await user.click(screen.getByRole("button", { name: "Войти" }));
    const alert = screen.getByRole("alert");
    expect(alert).toHaveTextContent("Неверный номер или код");
    // Демо-код не должен светиться в UI: панель — прототип, публичный деплой запрещён.
    expect(alert.textContent).not.toContain("1111");
  });
});
