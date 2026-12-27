import { render, screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import House from "@/components/house/House";
import { ROOM_BY_CATEGORY } from "@/components/house/rooms";
import { findCategory } from "@/lib/catalog";

const hrefs = () => screen.getAllByRole("link").map((link) => link.getAttribute("href") ?? "");

describe("House", () => {
  it("каждая сломанная вещь ведёт на существующую услугу выбранного города", () => {
    render(<House citySlug="khujand" />);

    const links = hrefs();
    expect(links.length).toBeGreaterThan(1);
    for (const href of links) {
      const [, city, category] = href.split("/");
      expect(city).toBe("khujand");
      expect(findCategory(category), href).toBeDefined();
    }
  });

  it("без города ведёт в Душанбе", () => {
    render(<House />);

    expect(hrefs().every((href) => href.startsWith("/dushanbe/"))).toBe(true);
    expect(screen.getByRole("link", { name: "Кран течёт: Замена смесителей и труб" })).toHaveAttribute(
      "href",
      "/dushanbe/zamena-smesiteley-i-trub",
    );
  });
});

describe("ROOM_BY_CATEGORY", () => {
  it.each(Object.entries(ROOM_BY_CATEGORY))("комната для %s есть в каталоге и рисуется", (slug, Room) => {
    expect(findCategory(slug)).toBeDefined();

    render(<Room />);

    for (const href of hrefs()) {
      expect(findCategory(href.split("/")[2]), href).toBeDefined();
    }
  });
});
