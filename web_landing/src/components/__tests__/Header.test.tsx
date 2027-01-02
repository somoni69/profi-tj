import { fireEvent, render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it, vi } from "vitest";
import Header from "@/components/Header";

const nav = vi.hoisted(() => ({ pathname: "/" }));
vi.mock("next/navigation", () => ({
  usePathname: () => nav.pathname,
  useRouter: () => ({ push: vi.fn() }),
}));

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
    expect(document.activeElement).toBe(screen.getByRole("button", { name: "Открыть меню" }));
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

  it("пока меню открыто, страница под ним не прокручивается", async () => {
    const user = userEvent.setup();
    render(<Header />);

    await user.click(screen.getByRole("button", { name: "Открыть меню" }));
    expect(document.documentElement.style.overflow).toBe("hidden");

    await user.keyboard("{Escape}");
    expect(document.documentElement.style.overflow).toBe("");
  });
});

describe("Header: плавающая шапка", () => {
  it("выбор города виден и без открытия меню", () => {
    render(<Header />);
    expect(screen.getByRole("button", { name: "Город: Душанбе" })).toBeInTheDocument();
  });

  it("«Оставить заявку» ведёт к форме страницы, где человек уже находится", () => {
    const { unmount } = render(<Header />);
    expect(screen.getByRole("link", { name: "Оставить заявку" })).toHaveAttribute("href", "/#request");
    unmount();

    nav.pathname = "/khujand/elektriki";
    render(<Header />);
    expect(screen.getByRole("link", { name: "Оставить заявку" })).toHaveAttribute(
      "href",
      "/khujand/elektriki#request",
    );
    nav.pathname = "/";
  });

  it("на страницу мастеров ведёт одна ссылка, без повтора в меню", () => {
    render(<Header />);
    const toMasters = screen.getAllByRole("link").filter((a) => a.getAttribute("href") === "/master");
    expect(toMasters).toHaveLength(1);
  });

  it("при прокрутке собирается в остров и возвращается обратно", () => {
    const { container } = render(<Header />);
    const bar = container.querySelector("header > div");
    expect(bar).toHaveClass("border-transparent");

    vi.stubGlobal("scrollY", 300);
    fireEvent.scroll(window);
    expect(bar).toHaveClass("border-navy", "bg-white");

    vi.stubGlobal("scrollY", 0);
    fireEvent.scroll(window);
    expect(bar).toHaveClass("border-transparent");
    vi.unstubAllGlobals();
  });
});
