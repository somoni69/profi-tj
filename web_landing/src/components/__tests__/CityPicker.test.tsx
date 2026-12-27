import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import CityLink from "@/components/CityLink";
import CityPicker from "@/components/CityPicker";
import { resetCity } from "@/lib/use-city";

const nav = vi.hoisted(() => ({ pathname: "/", push: vi.fn() }));
vi.mock("next/navigation", () => ({
  usePathname: () => nav.pathname,
  useRouter: () => ({ push: nav.push }),
}));

beforeEach(() => {
  nav.pathname = "/";
  nav.push.mockClear();
});
afterEach(resetCity);

describe("CityPicker", () => {
  it("на главной меняет город ссылок и запоминает его, никуда не уводя", async () => {
    render(
      <>
        <CityPicker />
        <CityLink slug="elektriki">Электрики</CityLink>
      </>,
    );
    expect(screen.getByRole("link")).toHaveAttribute("href", "/dushanbe/elektriki");

    const user = userEvent.setup();
    await user.click(screen.getByRole("button", { name: /Город/ }));
    await user.click(screen.getByRole("option", { name: "Худжанд" }));

    expect(screen.getByRole("link")).toHaveAttribute("href", "/khujand/elektriki");
    expect(window.localStorage.getItem("profi_city")).toBe("khujand");
    expect(nav.push).not.toHaveBeenCalled();
  });

  it("на странице города открывает страницу нового города", async () => {
    nav.pathname = "/kulob";
    render(<CityPicker />);

    const user = userEvent.setup();
    await user.click(screen.getByRole("button", { name: "Город: Куляб" }));
    await user.click(screen.getByRole("option", { name: "Бохтар" }));

    expect(nav.push).toHaveBeenCalledWith("/bokhtar");
  });

  it("на странице услуги открывает ту же услугу в новом городе", async () => {
    nav.pathname = "/kulob/elektriki";
    render(<CityPicker />);
    expect(screen.getByRole("button", { name: "Город: Куляб" })).toBeInTheDocument();

    const user = userEvent.setup();
    await user.click(screen.getByRole("button", { name: /Город/ }));
    await user.click(screen.getByRole("option", { name: "Бохтар" }));

    expect(nav.push).toHaveBeenCalledWith("/bokhtar/elektriki");
  });

  it("город из адреса страницы подхватывают остальные ссылки", () => {
    nav.pathname = "/kulob/elektriki";
    render(
      <>
        <CityPicker />
        <CityLink slug="klining">Клининг</CityLink>
      </>,
    );
    expect(screen.getByRole("link")).toHaveAttribute("href", "/kulob/klining");
  });

  it("работает с клавиатуры: стрелки, Enter, Escape", async () => {
    const user = userEvent.setup();
    render(<CityPicker />);
    const button = screen.getByRole("button", { name: "Город: Душанбе" });

    button.focus();
    await user.keyboard("{ArrowDown}{ArrowDown}{Enter}");
    expect(button).toHaveAccessibleName("Город: Худжанд");
    expect(button).toHaveFocus();

    await user.keyboard("{Enter}{ArrowUp}{Escape}");
    expect(screen.queryByRole("listbox")).toBeNull();
    expect(button).toHaveAccessibleName("Город: Худжанд");
  });

  it("закрывается по клику мимо и по повторному клику на кнопку", async () => {
    const user = userEvent.setup();
    render(<CityPicker />);
    const button = screen.getByRole("button", { name: /Город/ });

    await user.click(button);
    expect(screen.getByRole("option", { selected: true })).toHaveTextContent("Душанбе");
    await user.click(document.body);
    expect(screen.queryByRole("listbox")).toBeNull();

    await user.click(button);
    await user.click(button);
    expect(screen.queryByRole("listbox")).toBeNull();
  });

  it("чужое значение в хранилище не попадает в адреса", () => {
    window.localStorage.setItem("profi_city", "../admin");
    render(<CityLink slug="klining">Клининг</CityLink>);
    expect(screen.getByRole("link")).toHaveAttribute("href", "/dushanbe/klining");
  });
});
