import type { MetadataRoute } from "next";
import { getSpecialists } from "@/lib/api";
import { CITIES, allCategories } from "@/lib/catalog";
import { getSiteUrl, isUuid } from "@/lib/config";
import { categoryPagePath, cityPagePath, specialistPagePath } from "@/lib/seo";

// Sitemap пересобирается раз в час вместе с ISR-страницами (аудит W-M6):
// иначе новые мастера попадают в карту только при редеплое.
export const revalidate = 3600;

export default async function sitemap(): Promise<MetadataRoute.Sitemap> {
  const siteUrl = getSiteUrl();

  // /master — страница сбора лидов, не SEO-посадочная (аудит M24).
  // lastModified не ставим «сейчас» на каждый пересбор: карта обновляется
  // раз в час, и ложная свежесть всех URL сбивает обход.
  const staticPages: MetadataRoute.Sitemap = [
    { url: `${siteUrl}/`, changeFrequency: "weekly", priority: 1 },
    { url: `${siteUrl}/privacy`, changeFrequency: "yearly", priority: 0.2 },
  ];

  const cityPages: MetadataRoute.Sitemap = CITIES.map((city) => ({
    url: `${siteUrl}${cityPagePath(city.slug)}`,
    changeFrequency: "weekly" as const,
    priority: 0.9,
  }));

  const categoryPages: MetadataRoute.Sitemap = CITIES.flatMap((city) =>
    allCategories().map((category) => ({
      url: `${siteUrl}${categoryPagePath(city.slug, category.slug)}`,
      changeFrequency: "daily" as const,
      priority: category.children.length > 0 ? 0.8 : 0.7,
    })),
  );

  // В sitemap только реальные анкеты: demo — вымышленные люди с фейковыми
  // рейтингами, просить поисковик индексировать их нельзя (аудит H4).
  // Ограничение выборки (MAX_SPECIALIST_PAGES) здесь то же, что на страницах
  // каталога: при очень большом каталоге карта содержит первые N анкет.
  // API недоступен — отдаём статику и посадочные, а не 500: иначе падает
  // и /sitemap.xml, и prerender при сборке.
  let specialistPages: MetadataRoute.Sitemap = [];
  try {
    const result = await getSpecialists({});
    if (result.source === "api") {
      specialistPages = result.data
        // Идентификатор из БД уходит в URL — только корректные UUID (аудит W-M5).
        .filter((specialist) => isUuid(specialist.id))
        .map((specialist) => ({
          url: `${siteUrl}${specialistPagePath(specialist.id)}`,
          changeFrequency: "weekly" as const,
          priority: 0.6,
        }));
    }
  } catch {
    specialistPages = [];
  }

  return [...staticPages, ...cityPages, ...categoryPages, ...specialistPages];
}
