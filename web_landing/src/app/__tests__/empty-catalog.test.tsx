import { render, screen, within } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import CategoryCityPage from "@/app/[city]/[categorySlug]/page";
import MasterPage from "@/app/master/page";
import SpecialistNotFound from "@/app/specialists/[id]/not-found";
import SpecialistProfilePage, { generateMetadata } from "@/app/specialists/[id]/page";
import { getPaymentsEnabled } from "@/lib/api";

/** Живой API без одобренных мастеров: так выглядит production на старте. */
const CATEGORY = { id: "c1", parent_id: null, slug: "santekhniki", children: [] };
const CITY = { id: "t1", slug: "dushanbe" };
const MASTER = {
  id: "018f5a10-7c2a-7a11-8b01-000000000001",
  name: "Далер",
  avatar_url: null,
  bio: null,
  experience_years: 3,
  is_verified_passport: false,
  rating_avg: "0.00",
  reviews_count: 0,
  completed_orders_count: 0,
  is_available: true,
  city: { ...CITY, name_ru: "Душанбе" },
  services: [
    { category_id: "c1", category_slug: "santekhniki", price_from_tjs: "50.00", price_unit: "project" },
  ],
};

let base = 0;

function stubApi({ masters = [], plans }: { masters?: unknown[]; plans?: () => Response } = {}) {
  // Свой адрес на каждый тест: каталог и города кэшируются в модуле на минуту.
  vi.stubEnv("NEXT_PUBLIC_API_URL", `https://api${++base}.example.tj`);
  vi.stubGlobal(
    "fetch",
    vi.fn(async (url: string) => {
      if (url.endsWith("/catalog/categories")) return Response.json({ data: [CATEGORY] });
      if (url.endsWith("/catalog/cities")) return Response.json({ data: [CITY] });
      if (url.endsWith("/plans") && plans) return plans();
      if (url.includes("/specialists?")) return Response.json({ data: masters, meta: { last_page: 1 } });
      const profile = (masters as { id: string }[]).find((m) => url.endsWith(`/specialists/${m.id}`));
      if (profile) return Response.json({ data: { ...profile, portfolio: [], reviews: [] } });
      return Response.json({}, { status: 404 });
    }),
  );
}

const plansWith = (enabled: unknown) => () => Response.json({ data: { payments_enabled: enabled } });

const renderCategory = async () =>
  render(
    await CategoryCityPage({
      params: Promise.resolve({ city: "dushanbe", categorySlug: "santekhniki" }),
    }),
  );

const schemaTypes = (container: HTMLElement) =>
  (
    JSON.parse(container.querySelector('script[type="application/ld+json"]')!.textContent!) as {
      "@type": string;
    }[]
  ).map((node) => node["@type"]);

beforeEach(() => stubApi());

afterEach(() => {
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
});

describe("страница услуги", () => {
  it("без мастеров ведёт к заявке и к анкете мастера, без примеров и списка в разметке", async () => {
    const { container } = await renderCategory();
    const section = within(screen.getByRole("region", { name: "Анкеты мастеров" }));

    expect(section.getByText(/пока нет/)).toBeInTheDocument();
    expect(section.getByRole("link", { name: "Оставить заявку" })).toHaveAttribute("href", "#request");
    expect(section.getByRole("link", { name: "Оставить анкету мастера" })).toHaveAttribute(
      "href",
      "/master",
    );
    expect(screen.queryByRole("note")).not.toBeInTheDocument();
    expect(schemaTypes(container)).not.toContain("ItemList");
    expect(container.innerHTML).not.toContain("aggregateRating");
  });

  it("с первым мастером показывает анкету, а рейтинга без отзывов нет", async () => {
    stubApi({ masters: [MASTER] });
    const { container } = await renderCategory();
    const section = within(screen.getByRole("region", { name: "Анкеты мастеров" }));

    expect(section.getByText("Далер")).toBeInTheDocument();
    // Без явной колонки длинное имя распирает сетку, и телефон листает страницу вбок.
    expect(section.getByText("Далер").closest("article")!.parentElement).toHaveClass("grid-cols-1");
    expect(section.queryByText(/пока нет\./)).not.toBeInTheDocument();
    expect(schemaTypes(container)).toContain("ItemList");
    expect(container.innerHTML).not.toContain("aggregateRating");
  });
});

describe("приём оплаты на странице мастера", () => {
  it("закрыт: прямо сказано, что пакет купить пока нельзя", async () => {
    stubApi({ plans: plansWith(false) });
    render(await MasterPage());
    expect(screen.getByText(/приём оплаты ещё не открыт/)).toBeInTheDocument();
    expect(screen.queryByText(/оплачивают переводом/)).not.toBeInTheDocument();
  });

  it("открыт: сказано, как платить", async () => {
    stubApi({ plans: plansWith(true) });
    render(await MasterPage());
    expect(screen.getByText(/оплачивают переводом/)).toBeInTheDocument();
    expect(screen.queryByText(/ещё не открыт/)).not.toBeInTheDocument();
  });

  it("сбой, чужой формат и демо-режим дают «неизвестно», а не ошибку", async () => {
    stubApi({ plans: () => Response.json({}, { status: 500 }) });
    expect(await getPaymentsEnabled()).toBeNull();
    stubApi({ plans: plansWith("yes") });
    expect(await getPaymentsEnabled()).toBeNull();
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");
    expect(await getPaymentsEnabled()).toBeNull();
  });
});

it("неизвестный мастер: свой заголовок и путь к заявке", async () => {
  expect(await generateMetadata({ params: Promise.resolve({ id: MASTER.id }) })).toEqual({
    title: "Анкета не найдена | Profi TJ",
  });
  render(<SpecialistNotFound />);
  expect(screen.getByRole("link", { name: "Оставить заявку" })).toHaveAttribute("href", "/#request");
});

it("анкета без города и услуг ведёт к общей заявке, а не в тупик", async () => {
  stubApi({ masters: [{ ...MASTER, city: null, services: [] }] });
  render(await SpecialistProfilePage({ params: Promise.resolve({ id: MASTER.id }) }));

  expect(screen.queryByRole("form")).not.toBeInTheDocument();
  expect(screen.getByRole("link", { name: "Оставить заявку" })).toHaveAttribute("href", "/#request");
});
