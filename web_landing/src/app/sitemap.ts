import type { MetadataRoute } from "next";
import { CITIES, allCategories } from "@/lib/catalog";
import { getSiteUrl } from "@/lib/config";
import { DEMO_SPECIALISTS } from "@/lib/demo-data";
import { categoryPagePath, specialistPagePath } from "@/lib/seo";

export default function sitemap(): MetadataRoute.Sitemap {
  const siteUrl = getSiteUrl();
  const now = new Date();

  const staticPages: MetadataRoute.Sitemap = [
    { url: `${siteUrl}/`, lastModified: now, changeFrequency: "weekly", priority: 1 },
    { url: `${siteUrl}/master`, lastModified: now, changeFrequency: "weekly", priority: 0.9 },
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

  // Demo-анкеты (вымышленные). Интегратору: при живом API заменить на
  // выборку реальных мастеров (GET /specialists), demo-id не индексировать.
  const specialistPages: MetadataRoute.Sitemap = DEMO_SPECIALISTS.map((specialist) => ({
    url: `${siteUrl}${specialistPagePath(specialist.id)}`,
    lastModified: now,
    changeFrequency: "weekly" as const,
    priority: 0.6,
  }));

  return [...staticPages, ...categoryPages, ...specialistPages];
}