import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { expect, it, vi } from "vitest";
import ErrorPage from "@/app/error";

it("«Попробовать снова» заново запрашивает страницу, Telegram без ссылки не обещает", async () => {
  vi.spyOn(console, "error").mockImplementation(() => {});
  vi.stubEnv("NEXT_PUBLIC_TELEGRAM_URL", "");
  const retry = vi.fn();
  render(<ErrorPage error={new Error("API 502")} retry={retry} />);

  await userEvent.setup().click(screen.getByRole("button", { name: "Попробовать снова" }));

  expect(retry).toHaveBeenCalledTimes(1);
  expect(screen.queryByText(/Telegram/)).toBeNull();
  expect(screen.getByRole("link", { name: "На главную" })).toHaveAttribute("href", "/");
});
