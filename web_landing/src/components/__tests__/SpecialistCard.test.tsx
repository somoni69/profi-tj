import { render, screen } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import SpecialistCard from "@/components/SpecialistCard";
import type { SpecialistCard as SpecialistCardData } from "@/lib/types";

const UUID = "018f5a10-7c2a-7a11-8b01-000000000001";

function makeSpecialist(overrides: Partial<SpecialistCardData> = {}): SpecialistCardData {
  return {
    id: UUID,
    name: "Далер Рахимов",
    avatar_url: null,
    bio: "Сантехник с опытом.",
    experience_years: 7,
    is_verified_passport: true,
    rating_avg: "4.90",
    reviews_count: 12,
    completed_orders_count: 40,
    is_available: true,
    city: { id: "c1", slug: "dushanbe", name_ru: "Душанбе" },
    services: [
      {
        category_id: "cat-1",
        category_slug: "santekhniki",
        price_from_tjs: "50.00",
        price_unit: "project",
      },
    ],
    ...overrides,
  };
}

afterEach(() => {
  vi.unstubAllEnvs();
});

describe("SpecialistCard: безопасность ссылок и аватара", () => {
  it("не рендерит <img> для аватара с чужого хоста", () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.profi.tj");
    vi.stubEnv("NEXT_PUBLIC_MEDIA_URL", "https://media.profi.tj");

    const { container } = render(
      <SpecialistCard
        specialist={makeSpecialist({ avatar_url: "https://evil.example.com/track.png" })}
      />,
    );

    expect(container.querySelector("img")).toBeNull();
    // Вместо картинки — инициалы.
    expect(container.textContent).toContain("ДР");
  });

  it("не рендерит <img> для не-https аватара", () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.profi.tj");

    const { container } = render(
      <SpecialistCard specialist={makeSpecialist({ avatar_url: "http://api.profi.tj/a.png" })} />,
    );

    expect(container.querySelector("img")).toBeNull();
  });

  it("не делает ссылку из имени при не-UUID идентификаторе", () => {
    render(<SpecialistCard specialist={makeSpecialist({ id: "../../admin/users" })} />);

    const heading = screen.getByRole("heading", { level: 3 });
    expect(heading.querySelector("a")).toBeNull();
    expect(heading.textContent).toBe("Далер Рахимов");
  });

  it("делает ссылку из имени при корректном UUID", () => {
    render(<SpecialistCard specialist={makeSpecialist()} />);

    const link = screen.getByRole("link", { name: "Далер Рахимов" });
    expect(link.getAttribute("href")).toContain(UUID);
  });
});

describe("SpecialistCard: данные", () => {
  it("показывает рейтинг с одним знаком и город", () => {
    render(<SpecialistCard specialist={makeSpecialist()} />);

    expect(screen.getByText("4.9")).toBeTruthy();
    expect(screen.getByText(/Душанбе/)).toBeTruthy();
  });

  it("неизвестная единица цены не ломает строку услуги", () => {
    const { container } = render(
      <SpecialistCard
        specialist={makeSpecialist({
          services: [
            {
              category_id: "cat-1",
              category_slug: "santekhniki",
              price_from_tjs: "50.00",
              price_unit: "shift" as never,
            },
          ],
        })}
      />,
    );

    expect(container.textContent).not.toContain("undefined");
    expect(container.textContent).toContain("от 50 сомони");
  });

  it("без города не падает", () => {
    render(<SpecialistCard specialist={makeSpecialist({ city: null })} />);
    expect(screen.getByText(/Город не указан/)).toBeTruthy();
  });
});
