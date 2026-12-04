/** SEO: метаданные и JSON-LD (Schema.org) для страниц /[city]/[categorySlug]. */

import type { CatalogCategory, CatalogCity } from "./catalog";
import { findCategory, findCategoryWithParent, findCity } from "./catalog";
import { OG_ALTERNATE_LOCALES, OG_LOCALE } from "./i18n";
import type { SpecialistCard, SpecialistProfile } from "./types";

export const SITE_NAME = "Profi TJ";

/** Общее OG-изображение сайта (public/brand/og_image.png). */
export const OG_IMAGE_PATH = "/brand/og_image.png";
export const OG_IMAGE_WIDTH = 1024;
export const OG_IMAGE_HEIGHT = 1024;

/** Описание OG-изображения (используется и в alt, и в подписи). */
export function ogImage(siteUrl: string): {
  url: string;
  width: number;
  height: number;
  alt: string;
} {
  return {
    url: `${siteUrl}${OG_IMAGE_PATH}`,
    width: OG_IMAGE_WIDTH,
    height: OG_IMAGE_HEIGHT,
    alt: SITE_NAME,
  };
}

/** Безопасная сериализация JSON-LD для <script>: экранируем «<», чтобы данные не закрыли тег. */
export function serializeJsonLd(data: unknown): string {
  return JSON.stringify(data).replace(/</g, "\\u003c");
}

export function categoryPagePath(citySlug: string, categorySlug: string): string {
  return `/${citySlug}/${categorySlug}`;
}

export function buildSeoTitle(city: CatalogCity, category: CatalogCategory): string {
  return `${category.name.ru} в ${city.nameIn.ru} — проверенные мастера с отзывами | ${SITE_NAME}`;
}

export function buildSeoDescription(city: CatalogCity, category: CatalogCategory): string {
  const lead = Number(category.leadPriceTjs);
  return (
    `${category.name.ru} в ${city.nameIn.ru}: анкеты мастеров с бейджем «Паспорт проверен», ` +
    `рейтинги и отзывы по реальным заказам. Отклик мастера от ${lead} сомони. ` +
    `Оставьте заявку и выберите усто по рейтингу.`
  );
}

export interface SeoMetadata {
  title: string;
  description: string;
  alternates: { canonical: string; languages: Record<string, string> };
  openGraph: {
    title: string;
    description: string;
    url: string;
    siteName: string;
    locale: string;
    alternateLocale: string[];
    // Next shallow-merge заменяет openGraph целиком (аудит M22) —
    // images должны быть в каждом page-метадатом, не только в layout.
    images: { url: string; width: number; height: number; alt: string }[];
    type: "website" | "profile";
  };
}

export function buildSeoMetadata(params: {
  city: CatalogCity;
  category: CatalogCategory;
  siteUrl: string;
}): SeoMetadata {
  const { city, category, siteUrl } = params;
  const url = `${siteUrl}${categoryPagePath(city.slug, category.slug)}`;
  const title = buildSeoTitle(city, category);
  const description = buildSeoDescription(city, category);
  return {
    title,
    description,
    alternates: {
      canonical: url,
      languages: { "ru-RU": url },
    },
    openGraph: {
      title,
      description,
      url,
      siteName: SITE_NAME,
      locale: OG_LOCALE,
      alternateLocale: OG_ALTERNATE_LOCALES,
      images: [ogImage(siteUrl)],
      type: "website",
    },
  };
}

/**
 * Метаданные статических страниц (главная, /master, /report).
 *
 * Next.js shallow-merge заменяет openGraph целиком: если в page-метаданных
 * нет images — картинка пропадает, даже если она объявлена в layout
 * (аудит M22). Поэтому каждая страница собирает полный openGraph.
 */
export function buildStaticMetadata(params: {
  title: string;
  description: string;
  /** Путь страницы от корня: "/", "/master". */
  path: string;
  siteUrl: string;
  type?: "website" | "profile";
  /** Отдельные тексты для OG, если они отличаются от title/description. */
  ogTitle?: string;
  ogDescription?: string;
}): SeoMetadata {
  const { title, description, path, siteUrl, type = "website" } = params;
  const url = `${siteUrl}${path}`;
  return {
    title,
    description,
    alternates: {
      canonical: url,
      languages: { "ru-RU": url },
    },
    openGraph: {
      title: params.ogTitle ?? title,
      description: params.ogDescription ?? description,
      url,
      siteName: SITE_NAME,
      locale: OG_LOCALE,
      alternateLocale: OG_ALTERNATE_LOCALES,
      images: [ogImage(siteUrl)],
      type,
    },
  };
}

export interface JsonLdParams {
  city: CatalogCity;
  category: CatalogCategory;
  specialists: SpecialistCard[];
  siteUrl: string;
}

/** JSON-LD: Service + ItemList анкет + BreadcrumbList. */
export function buildJsonLd(params: JsonLdParams): Record<string, unknown>[] {
  const { city, category, specialists, siteUrl } = params;
  const url = `${siteUrl}${categoryPagePath(city.slug, category.slug)}`;
  const serviceName = `${category.name.ru} в ${city.nameIn.ru}`;

  // ProfessionalService + address/geo (аудит M23): Google показывает
  // локальный блок только для LocalBusiness-типов с адресом и координатами.
  const service = {
    "@context": "https://schema.org",
    "@type": "ProfessionalService",
    name: serviceName,
    serviceType: category.name.ru,
    url,
    address: { "@type": "PostalAddress", addressLocality: city.name.ru, addressCountry: "TJ" },
    geo: { "@type": "GeoCoordinates", latitude: city.centerLat, longitude: city.centerLng },
    areaServed: { "@type": "City", name: city.name.ru },
    provider: { "@type": "Organization", name: SITE_NAME, url: siteUrl },
  };

  const itemList = {
    "@context": "https://schema.org",
    "@type": "ItemList",
    name: `Мастера: ${serviceName}`,
    numberOfItems: specialists.length,
    itemListElement: specialists.map((specialist, index) => {
      const person: Record<string, unknown> = {
        "@type": "Person",
        name: specialist.name,
        description: specialist.bio ?? "",
        jobTitle: category.name.ru,
        address: { "@type": "PostalAddress", addressLocality: specialist.city?.name_ru },
      };
      if (specialist.reviews_count > 0) {
        person.aggregateRating = {
          "@type": "AggregateRating",
          ratingValue: specialist.rating_avg,
          reviewCount: specialist.reviews_count,
          bestRating: "5",
          worstRating: "1",
        };
      }
      return { "@type": "ListItem", position: index + 1, item: person };
    }),
  };

  const withParent = findCategoryWithParent(category.slug);
  const crumbs: { name: string; item: string }[] = [{ name: "Главная", item: siteUrl }];
  if (withParent?.parent) {
    crumbs.push({
      name: withParent.parent.name.ru,
      item: `${siteUrl}${categoryPagePath(city.slug, withParent.parent.slug)}`,
    });
  }
  crumbs.push({ name: serviceName, item: url });

  const breadcrumbList = {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: crumbs.map((crumb, index) => ({
      "@type": "ListItem",
      position: index + 1,
      name: crumb.name,
      item: crumb.item,
    })),
  };

  return [service, itemList, breadcrumbList];
}

/** SEO публичной анкеты мастера /specialists/[id]. */

export function specialistPagePath(id: string): string {
  return `/specialists/${id}`;
}

function specialistServiceName(profile: SpecialistProfile): string {
  const slug = profile.services[0]?.category_slug;
  return (slug ? findCategory(slug)?.name.ru : undefined) ?? "Мастер";
}

function specialistCityNameIn(profile: SpecialistProfile): string {
  const city = profile.city?.slug ? findCity(profile.city.slug) : undefined;
  return city?.nameIn.ru ?? profile.city?.name_ru ?? "Таджикистане";
}

export function buildSpecialistTitle(profile: SpecialistProfile): string {
  return `${profile.name} — ${specialistServiceName(profile)} в ${specialistCityNameIn(profile)} | ${SITE_NAME}`;
}

export function buildSpecialistDescription(profile: SpecialistProfile): string {
  const rating = Number(profile.rating_avg).toFixed(1);
  const rawBio = profile.bio ?? "";
  const bio = rawBio.length > 160 ? `${rawBio.slice(0, 157)}…` : rawBio;
  const verified = profile.is_verified_passport ? " Паспорт проверен." : "";
  return (
    `${profile.name}: ${bio} Рейтинг ${rating}, ${profile.reviews_count} отзывов, ` +
    `${profile.completed_orders_count} выполненных заказов.${verified}`
  );
}

export function buildSpecialistMetadata(params: {
  profile: SpecialistProfile;
  siteUrl: string;
}): SeoMetadata {
  const { profile, siteUrl } = params;
  const url = `${siteUrl}${specialistPagePath(profile.id)}`;
  const title = buildSpecialistTitle(profile);
  const description = buildSpecialistDescription(profile);
  return {
    title,
    description,
    alternates: {
      canonical: url,
      languages: { "ru-RU": url },
    },
    openGraph: {
      title,
      description,
      url,
      siteName: SITE_NAME,
      locale: OG_LOCALE,
      alternateLocale: OG_ALTERNATE_LOCALES,
      images: [ogImage(siteUrl)],
      type: "profile",
    },
  };
}

/** JSON-LD: Person (с рейтингом и отзывами) + BreadcrumbList. */
export function buildSpecialistJsonLd(params: {
  profile: SpecialistProfile;
  siteUrl: string;
}): Record<string, unknown>[] {
  const { profile, siteUrl } = params;
  const url = `${siteUrl}${specialistPagePath(profile.id)}`;

  const person: Record<string, unknown> = {
    "@context": "https://schema.org",
    "@type": "Person",
    name: profile.name,
    description: profile.bio ?? "",
    jobTitle: specialistServiceName(profile),
    url,
    address: { "@type": "PostalAddress", addressLocality: profile.city?.name_ru },
  };
  if (profile.avatar_url) person.image = profile.avatar_url;
  if (profile.reviews_count > 0) {
    person.aggregateRating = {
      "@type": "AggregateRating",
      ratingValue: profile.rating_avg,
      reviewCount: profile.reviews_count,
      bestRating: "5",
      worstRating: "1",
    };
  }
  if (profile.reviews.length > 0) {
    person.review = profile.reviews.map((review) => {
      const item: Record<string, unknown> = {
        "@type": "Review",
        reviewRating: {
          "@type": "Rating",
          ratingValue: review.rating,
          bestRating: "5",
          worstRating: "1",
        },
        author: { "@type": "Person", name: review.client_name },
        datePublished: review.created_at,
      };
      if (review.comment) item.reviewBody = review.comment;
      return item;
    });
  }

  const crumbs: { name: string; item: string }[] = [{ name: "Главная", item: siteUrl }];
  const firstSlug = profile.services[0]?.category_slug;
  const citySlug = profile.city?.slug;
  if (firstSlug && citySlug && findCategory(firstSlug) && findCity(citySlug)) {
    crumbs.push({
      name: `${findCategory(firstSlug)!.name.ru} в ${specialistCityNameIn(profile)}`,
      item: `${siteUrl}${categoryPagePath(citySlug, firstSlug)}`,
    });
  }
  crumbs.push({ name: profile.name, item: url });

  const breadcrumbList = {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: crumbs.map((crumb, index) => ({
      "@type": "ListItem",
      position: index + 1,
      name: crumb.name,
      item: crumb.item,
    })),
  };

  return [person, breadcrumbList];
}