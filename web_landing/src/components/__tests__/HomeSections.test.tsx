import { render, screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import CityRoute from "@/components/CityRoute";
import RequestTalk from "@/components/RequestTalk";
import { findCategory, findCity } from "@/lib/catalog";

describe("CityRoute", () => {
  it("каждая остановка трассы ведёт на страницу существующего города и категории", () => {
    render(<CityRoute />);

    const links = screen.getAllByRole("link");
    expect(links.length).toBeGreaterThan(1);
    for (const link of links) {
      const [, city, category] = (link.getAttribute("href") ?? "").split("/");
      expect(findCity(city)?.name.ru).toBe(link.textContent);
      expect(findCategory(category)).toBeDefined();
    }
  });
});

describe("RequestTalk", () => {
  it("прямо говорит, что переписка вымышленная", () => {
    render(<RequestTalk />);

    expect(screen.getByText(/имена и цены вымышлены/)).toBeInTheDocument();
  });
});
