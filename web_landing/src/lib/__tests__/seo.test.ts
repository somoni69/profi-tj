import { describe, expect, it } from "vitest";
import { findCategory, findCity } from "@/lib/catalog";
import { DEMO_SPECIALISTS, getDemoSpecialists } from "@/lib/demo-data";
import {
  buildHomeJsonLd,
  buildJsonLd,
  buildSeoDescription,
  buildSeoMetadata,
  buildSeoTitle,
  buildSpecialistDescription,
  buildSpecialistJsonLd,
  buildSpecialistMetadata,
  buildSpecialistTitle,
  buildStaticMetadata,
  serializeJsonLd,
  specialistPagePath,
} from "@/lib/seo";

const SITE = "https://profi.tj";
const city = findCity("dushanbe")!;
const category = findCategory("santekhniki")!;

describe("SEO metadata builder: /dushanbe/santekhniki", () => {
  it("строит точный title", () => {
    expect(buildSeoTitle(city, category)).toBe(
      "Сантехники в Душанбе — проверенные мастера с отзывами | Profi TJ",
    );
  });

  it("description содержит услугу, город, бейдж и цену отклика", () => {
    const description = buildSeoDescription(city, category);
    expect(description).toContain("Сантехники в Душанбе");
    expect(description).toContain("Паспорт проверен");
    expect(description).toContain("от 5 сомони");
    expect(description.length).toBeLessThan(300);
  });

  it("для корневой категории цена отклика — минимум подкатегорий, не 0 (W2)", () => {
    // klining: подкатегории 4/6/4/6/7 сомони → минимум 4.
    const root = findCategory("klining")!;
    const description = buildSeoDescription(city, root);
    expect(description).toContain("от 4 сомони");
    expect(description).not.toContain("от 0 сомони");
  });

  it("canonical и OpenGraph указывают на страницу города×категории", () => {
    const meta = buildSeoMetadata({ city, category, siteUrl: SITE });
    expect(meta.alternates.canonical).toBe(`${SITE}/dushanbe/santekhniki`);
    expect(meta.openGraph.url).toBe(`${SITE}/dushanbe/santekhniki`);
    expect(meta.openGraph.locale).toBe("ru_RU");
    expect(meta.openGraph.siteName).toBe("Profi TJ");
    expect(meta.title).toBe(buildSeoTitle(city, category));
    expect(meta.twitter.card).toBe("summary");
    expect(meta.twitter.images).toEqual([`${SITE}/brand/og_image.png`]);
  });

  it("не объявляет несуществующую tg-альтернативу (B-M12)", () => {
    const meta = buildSeoMetadata({ city, category, siteUrl: SITE });
    expect(meta.openGraph.alternateLocale).toEqual([]);
    expect(meta.alternates.languages).toEqual({ "ru-RU": `${SITE}/dushanbe/santekhniki` });
  });

  it("склоняет город: «в Худжанде», «в Канибадаме»", () => {
    expect(buildSeoTitle(findCity("khujand")!, category)).toContain("в Худжанде");
    expect(buildSeoTitle(findCity("kanibadam")!, category)).toContain("в Канибадаме");
  });
});

describe("JSON-LD главной", () => {
  it("отдаёт Organization с логотипом, WebSite и FAQ без SearchAction", () => {
    const blocks = buildHomeJsonLd(SITE, [{ q: "Сколько стоит?", a: "Бесплатно." }]);
    expect(blocks.map((block) => block["@type"])).toEqual(["Organization", "WebSite", "FAQPage"]);
    expect(blocks[0].logo).toBe(`${SITE}/brand/icon_512x512.png`);
    expect(blocks[1]).toMatchObject({ name: "Profi TJ", inLanguage: "ru-RU", url: SITE });
    expect(JSON.stringify(blocks)).not.toContain("SearchAction");
    const questions = (blocks[2].mainEntity as { name: string }[]);
    expect(questions[0].name).toBe("Сколько стоит?");
  });
});

describe("SEO metadata builder: статические страницы (главная, /master)", () => {
  it("og:image с абсолютным URL есть у каждой страницы (аудит W-L1)", () => {
    const meta = buildStaticMetadata({
      title: "Profi TJ",
      description: "Проверенные мастера в Таджикистане",
      path: "/",
      siteUrl: SITE,
    });
    expect(meta.openGraph.images).toEqual([
      { url: `${SITE}/brand/og_image.png`, width: 1024, height: 1024, alt: "Profi TJ" },
    ]);
    expect(meta.openGraph.url).toBe(`${SITE}/`);
    expect(meta.alternates.canonical).toBe(`${SITE}/`);
    expect(meta.openGraph.locale).toBe("ru_RU");
    expect(meta.openGraph.siteName).toBe("Profi TJ");
    expect(meta.openGraph.alternateLocale).toEqual([]);
  });

  it("canonical и og:type для служебной страницы /report", () => {
    const meta = buildStaticMetadata({
      title: "Пожаловаться",
      description: "Подать жалобу на анкету мастера",
      path: "/report",
      siteUrl: SITE,
    });
    expect(meta.alternates.canonical).toBe(`${SITE}/report`);
    expect(meta.openGraph.url).toBe(`${SITE}/report`);
    expect(meta.openGraph.type).toBe("website");
    expect(meta.openGraph.images).toHaveLength(1);
  });

  it("og-тексты можно переопределить отдельно от title/description", () => {
    const meta = buildStaticMetadata({
      title: "Длинный заголовок страницы",
      description: "Длинное описание страницы",
      path: "/master",
      siteUrl: SITE,
      ogTitle: "Короткий OG-заголовок",
      ogDescription: "Короткое OG-описание",
    });
    expect(meta.title).toBe("Длинный заголовок страницы");
    expect(meta.openGraph.title).toBe("Короткий OG-заголовок");
    expect(meta.openGraph.description).toBe("Короткое OG-описание");
    expect(meta.twitter.title).toBe("Короткий OG-заголовок");
    expect(meta.twitter.description).toBe("Короткое OG-описание");
  });
});

describe("JSON-LD: ProfessionalService + ItemList + BreadcrumbList", () => {
  const specialists = getDemoSpecialists({ citySlug: "dushanbe", categorySlug: "santekhniki" });
  const blocks = buildJsonLd({ city, category, specialists, siteUrl: SITE });

  it("возвращает три блока нужных типов", () => {
    expect(blocks.map((block) => block["@type"])).toEqual([
      "ProfessionalService",
      "ItemList",
      "BreadcrumbList",
    ]);
    for (const block of blocks) {
      expect(block["@context"]).toBe("https://schema.org");
    }
  });

  it("ProfessionalService описывает услугу, город, адрес и гео (M23)", () => {
    const service = blocks[0];
    expect(service.name).toBe("Сантехники в Душанбе");
    expect(service.serviceType).toBe("Сантехники");
    expect(service.url).toBe(`${SITE}/dushanbe/santekhniki`);
    expect(service.areaServed).toEqual({ "@type": "City", name: "Душанбе" });
    expect(service.address).toMatchObject({ "@type": "PostalAddress", addressLocality: "Душанбе", addressCountry: "TJ" });
    expect(service.geo).toMatchObject({ "@type": "GeoCoordinates", latitude: 38.5598 });
    expect(service.provider).toMatchObject({ "@type": "Organization", name: "Profi TJ" });
  });

  it("ItemList перечисляет анкеты с позициями и рейтингом", () => {
    const itemList = blocks[1] as {
      numberOfItems: number;
      itemListElement: { position: number; item: Record<string, unknown> }[];
    };
    expect(specialists.length).toBeGreaterThan(0);
    expect(itemList.numberOfItems).toBe(specialists.length);
    itemList.itemListElement.forEach((entry, index) => {
      expect(entry.position).toBe(index + 1);
      expect(entry.item["@type"]).toBe("Person");
      expect(entry.item.aggregateRating).toMatchObject({
        "@type": "AggregateRating",
        ratingValue: specialists[index].rating_avg,
      });
      expect(entry.item.url).toBe(`${SITE}/specialists/${specialists[index].id}`);
    });
  });

  it("BreadcrumbList: Главная → корневая категория → текущая страница", () => {
    const crumbs = blocks[2].itemListElement as {
      position: number;
      name: string;
      item: string;
    }[];
    expect(crumbs).toHaveLength(3);
    expect(crumbs[0]).toMatchObject({ position: 1, name: "Главная", item: SITE });
    expect(crumbs[1]).toMatchObject({
      position: 2,
      name: "Сантехника и электрика",
      item: `${SITE}/dushanbe/santehnika-i-elektrika`,
    });
    expect(crumbs[2]).toMatchObject({
      position: 3,
      name: "Сантехники в Душанбе",
      item: `${SITE}/dushanbe/santekhniki`,
    });
  });

  it("для корневой категории крошки из двух уровней", () => {
    const rootBlocks = buildJsonLd({
      city,
      category: findCategory("klining")!,
      specialists: [],
      siteUrl: SITE,
    });
    expect((rootBlocks[2].itemListElement as unknown[]).length).toBe(2);
    expect(rootBlocks[1].numberOfItems).toBe(0);
  });

  it("serializeJsonLd экранирует «<» (защита от закрытия script-тега)", () => {
    const serialized = serializeJsonLd({ evil: "</script><script>alert(1)</script>" });
    expect(serialized).not.toContain("</script>");
    expect(JSON.parse(serialized).evil).toBe("</script><script>alert(1)</script>");
  });
});

describe("SEO анкеты мастера: /specialists/[id]", () => {
  const profile = DEMO_SPECIALISTS.find((s) => s.name === "Далер Рахимов")!;

  it("specialistPagePath строит путь анкеты", () => {
    expect(specialistPagePath(profile.id)).toBe(`/specialists/${profile.id}`);
  });

  it("title: имя — услуга в городе (предложный падеж)", () => {
    expect(buildSpecialistTitle(profile)).toBe(
      "Далер Рахимов — Сантехники в Душанбе | Profi TJ",
    );
  });

  it("description содержит имя, рейтинг, заказы и бейдж, не длиннее 300", () => {
    const description = buildSpecialistDescription(profile);
    expect(description).toContain("Далер Рахимов");
    expect(description).toContain("Рейтинг 4.9");
    expect(description).toContain("87 отзывов");
    expect(description).toContain("Паспорт проверен");
    expect(description.length).toBeLessThan(300);
  });

  it("canonical и OpenGraph type=profile указывают на анкету", () => {
    const meta = buildSpecialistMetadata({ profile, siteUrl: SITE });
    expect(meta.alternates.canonical).toBe(`${SITE}/specialists/${profile.id}`);
    expect(meta.openGraph.url).toBe(`${SITE}/specialists/${profile.id}`);
    expect(meta.openGraph.type).toBe("profile");
    expect(meta.openGraph.siteName).toBe("Profi TJ");
    expect(meta.openGraph.alternateLocale).toEqual([]);
  });

  it("JSON-LD: Person с рейтингом и отзывами + BreadcrumbList", () => {
    const blocks = buildSpecialistJsonLd({ profile, siteUrl: SITE });
    expect(blocks.map((block) => block["@type"])).toEqual(["Person", "BreadcrumbList"]);

    const person = blocks[0];
    expect(person["@context"]).toBe("https://schema.org");
    expect(person.name).toBe("Далер Рахимов");
    expect(person.jobTitle).toBe("Сантехники");
    expect(person.url).toBe(`${SITE}/specialists/${profile.id}`);
    expect(person.address).toEqual({ "@type": "PostalAddress", addressLocality: "Душанбе" });
    expect(person.aggregateRating).toMatchObject({
      "@type": "AggregateRating",
      ratingValue: "4.90",
      reviewCount: 87,
    });
    const reviews = person.review as Record<string, unknown>[];
    expect(reviews).toHaveLength(profile.reviews.length);
    expect(reviews[0]).toMatchObject({
      "@type": "Review",
      author: { "@type": "Person", name: "Азиза" },
    });
  });

  it("BreadcrumbList: Главная → категория×город → имя мастера", () => {
    const blocks = buildSpecialistJsonLd({ profile, siteUrl: SITE });
    const crumbs = blocks[1].itemListElement as { position: number; name: string; item: string }[];
    expect(crumbs).toHaveLength(3);
    expect(crumbs[0]).toMatchObject({ position: 1, name: "Главная", item: SITE });
    expect(crumbs[1]).toMatchObject({
      position: 2,
      name: "Сантехники в Душанбе",
      item: `${SITE}/dushanbe/santekhniki`,
    });
    expect(crumbs[2]).toMatchObject({
      position: 3,
      name: "Далер Рахимов",
      item: `${SITE}/specialists/${profile.id}`,
    });
  });

  it("без отзывов нет aggregateRating и review, крошки из двух уровней", () => {
    const bare = { ...profile, reviews_count: 0, reviews: [], services: [] };
    const blocks = buildSpecialistJsonLd({ profile: bare, siteUrl: SITE });
    expect(blocks[0].aggregateRating).toBeUndefined();
    expect(blocks[0].review).toBeUndefined();
    expect(blocks[0].jobTitle).toBe("Мастер");
    expect((blocks[1].itemListElement as unknown[]).length).toBe(2);
  });
});