import { fireEvent, render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it } from "vitest";
import MoneyCalculator from "@/components/MoneyCalculator";
import { ROOT_CATEGORIES, contactPrice } from "@/lib/catalog";

describe("MoneyCalculator", () => {
  it("вычитает отклик и контакты из суммы заказа", () => {
    render(<MoneyCalculator />);
    // Сантехники: отклик 5, контакты 10.
    expect(screen.getByRole("status")).toHaveTextContent("185");

    fireEvent.change(screen.getByRole("slider"), { target: { value: "500" } });
    expect(screen.getByRole("status")).toHaveTextContent("485");
  });

  it("у другой услуги свои цены", async () => {
    render(<MoneyCalculator />);
    await userEvent.setup().click(screen.getByRole("button", { name: "Кондиционеры" }));

    expect(screen.getByRole("button", { name: "Кондиционеры" })).toHaveAttribute("aria-pressed", "true");
    // Кондиционеры: отклик 8, контакты 13.
    expect(screen.getByRole("status")).toHaveTextContent("179");
  });
});

describe("contactPrice", () => {
  it("держится в обещанных 8–13 сомони для всех услуг", () => {
    const prices = ROOT_CATEGORIES.flatMap((root) => root.children.map(contactPrice));
    expect(Math.min(...prices)).toBe(8);
    expect(Math.max(...prices)).toBe(13);
  });
});
