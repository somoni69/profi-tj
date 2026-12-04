import type { MetadataRoute } from "next";
import { getSpecialists } from "@/lib/api";
import { CITIES, allCategories } from "@/lib/catalog";
import { getSiteUrl, isUuid } from "@/lib/config";
import { categoryPagePath, specialistPagePath } from "@/lib/seo";

// Sitemap пересобирается раз в час вместе с ISR-страницами (аудит W-M6):
// иначе новые мастера попадают в карту только при редеплое.
export const revalidate = 3600;

export default async function sitemap(): Promise<MetadataRoute.Sitemap> {
  const siteUrl = getSiteUrl();
  const now = new Date();

  // /master — страница сбора лидов, не SEO-посадочная (аудит M24).
  const staticPages: MetadataRoute.Sitemap = [
    { url: `${siteUrl}/`, lastModified: now, changeFrequency: "weekly", priority: 1 },
    { url: `${siteUrl}/privacy`, lastModified: now, changeFrequency: "yearly", priority: 0.2 },
  ];

  const categoryPages: MetadataRoute.Sitemap = CITIES.flatMap((city) =>
    allCategories().map((category) => ({
      url: `${siteUrl}${categoryPagePath(city.slug, category.slug)}`,
      lastModified: now,
      changeFrequency: "daily" as const,
      priority: category.children.length > 0 ? 0.8 : 0.7,
    })),
  );

  // В sitemap только реальные анкеты: demo — вымышленные люди с фейковыми
  // рейтингами, просить поисковик индексировать их нельзя (аудит H4).
  // Ограничение выборки (MAX_SPECIALIST_PAGES) здесь то же, что на страницах
  // каталога: при очень большом каталоге карта содержит первые N анкет.
  const result = await getSpecialists({});
  const specialistPages: MetadataRoute.Sitemap =
    result.source === "api"
      ? result.data
          // Идентификатор из БД уходит в URL — только корректные UUID (аудит W-M5).
          .filter((specialist) => isUuid(specialist.id))
          .map((specialist) => ({
            url: `${siteUrl}${specialistPagePath(specialist.id)}`,
            lastModified: now,
            changeFrequency: "weekly" as const,
            priority: 0.6,
          }))
      : [];

  return [...staticPages, ...categoryPages, ...specialistPages];
}
