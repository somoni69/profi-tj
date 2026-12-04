import { describe, expect, it } from "vitest";
import { CITIES, ROOT_CATEGORIES, allCategories } from "@/lib/catalog";
import fixture from "./fixtures/backend-catalog.json";

/*
 * Контракт каталога (аудит C3): веб-каталог обязан быть подмножеством
 * каталога бэкенда — иначе форма мастера шлёт несуществующий category_slug
 * (422 → потерянная заявка), а SEO-страницы пустеют.
 * Fixture генерируется из сидера: php artisan catalog:export <path>.
 */

interface FixtureCategory {
  slug: string;
  name_ru: string;
  name_tg: string;
  lead_price_tjs: string;
  children: FixtureCategory[];
}

const backendCategories: FixtureCategory[] = fixture.categories;
const backendLeaves = backendCategories.flatMap((root) => root.children);
const backendSlugs = new Set(
  backendCategories.flatMap((root) => [root.slug, ...root.children.map((c) => c.slug)]),
);

describe("контракт каталога веб ↔ бэкенд", () => {
  it("все слаги веб-категорий существуют в бэкенде", () => {
    for (const category of allCategories()) {
      expect(backendSlugs.has(category.slug), `слаг ${category.slug} отсутствует в БД`).toBe(true);
    }
  });

  it("все слаги веб-городов существуют в бэкенде", () => {
    const backendCitySlugs = new Set(fixture.cities.map((city) => city.slug));
    for (const city of CITIES) {
      expect(backendCitySlugs.has(city.slug), `город ${city.slug} отсутствует в БД`).toBe(true);
    }
  });

  it("координаты центров городов совпадают с бэкендом", () => {
    for (const city of CITIES) {
      const backend = fixture.cities.find((c) => c.slug === city.slug)!;
      expect(Number(backend.center_lat), city.slug).toBeCloseTo(city.centerLat, 4);
      expect(Number(backend.center_lng), city.slug).toBeCloseTo(city.centerLng, 4);
    }
  });

  it("названия категорий совпадают с бэкендом", () => {
    const bySlug = new Map(
      [...backendCategories, ...backendLeaves].map((c) => [c.slug, c]),
    );
    for (const category of allCategories()) {
      expect(category.name.ru, category.slug).toBe(bySlug.get(category.slug)!.name_ru);
    }
  });

  it("tg-имена категорий совпадают с name_tg бэкенда (H13)", () => {
    const bySlug = new Map(
      [...backendCategories, ...backendLeaves].map((c) => [c.slug, c]),
    );
    for (const category of allCategories()) {
      expect(category.name.tg, category.slug).toBe(bySlug.get(category.slug)!.name_tg);
    }
  });

  it("цены откликов подкатегорий совпадают с бэкендом", () => {
    const priceBySlug = new Map(backendLeaves.map((c) => [c.slug, c.lead_price_tjs]));
    for (const root of ROOT_CATEGORIES) {
      for (const leaf of root.children) {
        expect(leaf.leadPriceTjs, leaf.slug).toBe(priceBySlug.get(leaf.slug));
      }
    }
  });

  it("у корневых ниш нет своей цены отклика (как в бэкенде)", () => {
    for (const root of ROOT_CATEGORIES) {
      const backend = backendCategories.find((c) => c.slug === root.slug)!;
      expect(root.leadPriceTjs, root.slug).toBe(backend.lead_price_tjs);
    }
  });

  it("структура корней и подкатегорий совпадает с бэкендом", () => {
    expect(ROOT_CATEGORIES.map((root) => root.slug)).toEqual(
      backendCategories.map((root) => root.slug),
    );
    for (const root of ROOT_CATEGORIES) {
      const backend = backendCategories.find((c) => c.slug === root.slug)!;
      expect(root.children.map((child) => child.slug), root.slug).toEqual(
        backend.children.map((child) => child.slug),
      );
    }
  });

  it("все категории бэкенда покрыты веб-лендингами", () => {
    const webSlugs = new Set(allCategories().map((c) => c.slug));
    for (const slug of backendSlugs) {
      expect(webSlugs.has(slug), `категория ${slug} без лендинга`).toBe(true);
    }
  });
});