import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it } from "vitest";
import Header from "@/components/Header";

describe("Header: мобильное меню", () => {
  it("закрытое меню отсутствует в DOM — ссылки не попадают в порядок табуляции", () => {
    render(<Header />);

    expect(screen.queryByRole("navigation", { name: "Мобильная навигация" })).toBeNull();
    const toggle = screen.getByRole("button", { name: "Открыть меню" });
    expect(toggle.getAttribute("aria-expanded")).toBe("false");
  });

  it("по клику меню появляется и aria-expanded переключается", async () => {
    const user = userEvent.setup();
    render(<Header />);

    await user.click(screen.getByRole("button", { name: "Открыть меню" }));

    expect(screen.getByRole("navigation", { name: "Мобильная навигация" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Закрыть меню" }).getAttribute("aria-expanded")).toBe("true");
  });

  it("кнопка «Стать мастером» внутри меню и Escape тоже закрывают его", async () => {
    const user = userEvent.setup();
    render(<Header />);

    await user.click(screen.getByRole("button", { name: "Открыть меню" }));
    const links = screen.getByRole("navigation", { name: "Мобильная навигация" }).querySelectorAll("a");
    await user.click(links[links.length - 1] as Element);
    expect(screen.queryByRole("navigation", { name: "Мобильная навигация" })).toBeNull();

    await user.click(screen.getByRole("button", { name: "Открыть меню" }));
    await user.keyboard("{Escape}");
    expect(screen.queryByRole("navigation", { name: "Мобильная навигация" })).toBeNull();
  });

  it("клик по ссылке закрывает меню", async () => {
    const user = userEvent.setup();
    render(<Header />);

    await user.click(screen.getByRole("button", { name: "Открыть меню" }));
    const mobileNav = screen.getByRole("navigation", { name: "Мобильная навигация" });
    const link = mobileNav.querySelector("a");
    expect(link).toBeTruthy();

    await user.click(link as Element);

    expect(screen.queryByRole("navigation", { name: "Мобильная навигация" })).toBeNull();
  });
});
