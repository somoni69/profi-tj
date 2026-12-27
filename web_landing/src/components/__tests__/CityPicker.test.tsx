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

    await userEvent.setup().selectOptions(screen.getByLabelText("Город"), "khujand");

    expect(screen.getByRole("link")).toHaveAttribute("href", "/khujand/elektriki");
    expect(window.localStorage.getItem("profi_city")).toBe("khujand");
    expect(nav.push).not.toHaveBeenCalled();
  });

  it("на странице услуги открывает ту же услугу в новом городе", async () => {
    nav.pathname = "/kulob/elektriki";
    render(<CityPicker />);
    expect(screen.getByLabelText("Город")).toHaveValue("kulob");

    await userEvent.setup().selectOptions(screen.getByLabelText("Город"), "bokhtar");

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

  it("чужое значение в хранилище не попадает в адреса", () => {
    window.localStorage.setItem("profi_city", "../admin");
    render(<CityLink slug="klining">Клининг</CityLink>);
    expect(screen.getByRole("link")).toHaveAttribute("href", "/dushanbe/klining");
  });
});
