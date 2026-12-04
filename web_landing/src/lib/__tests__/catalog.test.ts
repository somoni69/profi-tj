import { describe, expect, it } from "vitest";
import {
  CITIES,
  ROOT_CATEGORIES,
  allCategories,
  categoryLeafSlugs,
  findCategory,
  findCategoryWithParent,
  findCity,
  searchServices,
} from "@/lib/catalog";

const SLUG_RE = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;
const MONEY_RE = /^\d+\.\d{2}$/;

describe("каталог: города", () => {
  it("содержит ровно 6 городов с ожидаемыми слагами", () => {
    expect(CITIES.map((city) => city.slug)).toEqual([
      "dushanbe",
      "khujand",
      "bokhtar",
      "kulob",
      "kanibadam",
      "istaravshan",
    ]);
  });

  it("слаги городов латиницей и уникальны", () => {
    const slugs = CITIES.map((city) => city.slug);
    expect(new Set(slugs).size).toBe(slugs.length);
    for (const slug of slugs) expect(slug).toMatch(SLUG_RE);
  });

  it("координаты центров в пределах Таджикистана", () => {
    for (const city of CITIES) {
      expect(city.centerLat).toBeGreaterThan(36);
      expect(city.centerLat).toBeLessThan(41.5);
      expect(city.centerLng).toBeGreaterThan(67);
      expect(city.centerLng).toBeLessThan(72);
    }
  });

  it("Душанбе содержит 5 районов, включая 103 мкр", () => {
    const dushanbe = findCity("dushanbe")!;
    expect(dushanbe.districts.map((district) => district.name.ru)).toEqual([
      "И. Сомони",
      "Сино",
      "Фирдавси",
      "Шохмансур",
      "103 мкр",
    ]);
  });

  it("findCity возвращает undefined для неизвестного слага", () => {
    expect(findCity("moscow")).toBeUndefined();
  });
});

describe("каталог: категории и цены откликов", () => {
  it("5 корневых категорий с ожидаемыми слагами", () => {
    expect(ROOT_CATEGORIES.map((category) => category.slug)).toEqual([
      "santehnika-i-elektrika",
      "remont-bytovoy-tehniki",
      "klining",
      "usto-na-chas",
      "repetitory-i-avtoinstruktory",
    ]);
  });

  it("цены откликов подкатегорий идентичны сидеру", () => {
    const expected: Record<string, string> = {
      santekhniki: "5.00",
      elektriki: "5.00",
      "ustanovka-vodonagrevateley": "6.00",
      "prochistka-kanalizatsii": "7.00",
      "zamena-smesiteley-i-trub": "6.00",
      "stiralnye-mashiny": "7.00",
      holodilniki: "8.00",
      konditsionery: "8.00",
      "televizory-i-melkaya-tehnika": "5.00",
      "mikrovolnovki-i-pylesosy": "5.00",
      "uborka-kvartir": "4.00",
      "generalnaya-uborka": "6.00",
      "moyka-okon": "4.00",
      "himchistka-mebeli": "6.00",
      "uborka-posle-remonta": "7.00",
      "sborka-mebeli": "4.00",
      "melkiy-remont": "3.00",
      "naveshka-polok-i-karnizov": "3.00",
      "ustanovka-dverey": "6.00",
      "remont-okon-i-balkonov": "5.00",
      matematika: "5.00",
      "angliyskiy-yazyk": "5.00",
      "russkiy-yazyk": "5.00",
      avtoinstruktory: "8.00",
      fizika: "5.00",
    };
    const leaves = ROOT_CATEGORIES.flatMap((root) => root.children);
    expect(leaves).toHaveLength(25);
    for (const leaf of leaves) {
      expect(leaf.leadPriceTjs, leaf.slug).toBe(expected[leaf.slug]);
    }
  });

  it("все слаги категорий латиницей и уникальны (30 штук)", () => {
    const categories = allCategories();
    expect(categories).toHaveLength(30);
    const slugs = categories.map((category) => category.slug);
    expect(new Set(slugs).size).toBe(slugs.length);
    for (const slug of slugs) expect(slug).toMatch(SLUG_RE);
  });

  it("цены — строки decimal: подкатегории 3–10 сомони, корни 0.00", () => {
    for (const category of allCategories()) {
      expect(category.leadPriceTjs).toMatch(MONEY_RE);
      const price = Number(category.leadPriceTjs);
      if (category.children.length > 0) {
        // Корень — витрина ниши: заказ публикуется только в подкатегории.
        expect(price).toBe(0);
        continue;
      }
      expect(price).toBeGreaterThanOrEqual(3);
      expect(price).toBeLessThanOrEqual(10);
    }
  });

  it("findCategoryWithParent находит родителя подкатегории", () => {
    const found = findCategoryWithParent("santekhniki")!;
    expect(found.category.name.ru).toBe("Сантехники");
    expect(found.parent?.slug).toBe("santehnika-i-elektrika");
    const root = findCategoryWithParent("klining")!;
    expect(root.parent).toBeNull();
    expect(findCategoryWithParent("nope")).toBeUndefined();
  });

  it("categoryLeafSlugs раскрывает корень в подкатегории", () => {
    expect(categoryLeafSlugs(findCategory("klining")!)).toEqual([
      "uborka-kvartir",
      "generalnaya-uborka",
      "moyka-okon",
      "himchistka-mebeli",
      "uborka-posle-remonta",
    ]);
    expect(categoryLeafSlugs(findCategory("matematika")!)).toEqual(["matematika"]);
  });
});

describe("поиск/автокомплит услуг", () => {
  it("«Починить стиральную машину» → Стиральные машины", () => {
    const results = searchServices("Починить стиральную машину");
    expect(results.length).toBeGreaterThan(0);
    expect(results[0].category.slug).toBe("stiralnye-mashiny");
    expect(results[0].parent?.slug).toBe("remont-bytovoy-tehniki");
  });

  it("«Репетитор по математике» → Математика", () => {
    const results = searchServices("Репетитор по математике");
    expect(results[0].category.slug).toBe("matematika");
  });

  it("«уборка квартиры» → Уборка квартир", () => {
    expect(searchServices("уборка квартиры")[0].category.slug).toBe("uborka-kvartir");
  });

  it("«установить кондиционер» → Кондиционеры", () => {
    expect(searchServices("установить кондиционер")[0].category.slug).toBe("konditsionery");
  });

  it("«повесить полку» → Навеска полок и карнизов", () => {
    expect(searchServices("повесить полку")[0].category.slug).toBe("naveshka-polok-i-karnizov");
  });

  it("пустой/короткий/бессмысленный запрос не даёт подсказок", () => {
    expect(searchServices("")).toEqual([]);
    expect(searchServices("а")).toEqual([]);
    expect(searchServices("квантовый телепорт")).toEqual([]);
  });

  it("ограничивает выдачу лимитом и возвращает только подкатегории", () => {
    const results = searchServices("ремонт уборка репетитор", 3);
    expect(results.length).toBeLessThanOrEqual(3);
    for (const result of results) {
      expect(result.parent).not.toBeNull();
    }
  });
});