/** SEO: метаданные и JSON-LD (Schema.org) для страниц /[city]/[categorySlug]. */

import type { CatalogCategory, CatalogCity } from "./catalog";
import { CITIES, ROOT_CATEGORIES, findCategory, findCategoryWithParent, findCity } from "./catalog";
import { getTelegramUrl, isAllowedMediaUrl, isUuid } from "./config";
import { OG_ALTERNATE_LOCALES, OG_LOCALE } from "./i18n";
import { ordersLabel, ratingLabel, reviewsLabel } from "./labels";
import { serviceContent, serviceHeading, type FaqItem } from "./service-content";
import type { SpecialistCard, SpecialistProfile } from "./types";

export const SITE_NAME = "Profi TJ";

/** Общее OG-изображение сайта (public/brand/og_image.png). */
export const OG_IMAGE_PATH = "/brand/og_image.png";
export const OG_IMAGE_WIDTH = 1200;
export const OG_IMAGE_HEIGHT = 630;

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

export function cityPagePath(citySlug: string): string {
  return `/${citySlug}`;
}

const lowerFirst = (text: string) => text.charAt(0).toLowerCase() + text.slice(1);

/** Без «проверенные мастера с отзывами»: проверены не все, а отзывов может ещё не быть. */
export function buildSeoTitle(city: CatalogCity, category: CatalogCategory): string {
  return `${serviceHeading(city, category)} — бесплатная заявка | ${SITE_NAME}`;
}

/** Без выдуманных цен и устаревших платёжных условий: сейчас сервис бесплатный. */
export function buildSeoDescription(city: CatalogCity, category: CatalogCategory): string {
  const { jobs } = serviceContent(category);
  const topics = jobs.length > 0 ? jobs : category.children.map((child) => child.name.ru);
  return (
    `${serviceHeading(city, category)}: ${topics.slice(0, 3).map(lowerFirst).join(", ")}. ` +
    "Опишите задачу: подберём мастера и позвоним. Заявка бесплатная."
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
    images: { url: string; width?: number; height?: number; alt: string }[];
    type: "website" | "profile";
  };
  twitter: {
    card: "summary_large_image";
    title: string;
    description: string;
    images: string[];
  };
}

function twitterCard(title: string, description: string, imageUrl: string): SeoMetadata["twitter"] {
  return {
    card: "summary_large_image",
    title,
    description,
    images: [imageUrl],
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
  const image = ogImage(siteUrl);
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
      images: [image],
      type: "website",
    },
    twitter: twitterCard(title, description, image.url),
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
  const image = ogImage(siteUrl);
  const ogTitle = params.ogTitle ?? title;
  const ogDescription = params.ogDescription ?? description;
  return {
    title,
    description,
    alternates: {
      canonical: url,
      languages: { "ru-RU": url },
    },
    openGraph: {
      title: ogTitle,
      description: ogDescription,
      url,
      siteName: SITE_NAME,
      locale: OG_LOCALE,
      alternateLocale: OG_ALTERNATE_LOCALES,
      images: [image],
      type,
    },
    twitter: twitterCard(ogTitle, ogDescription, image.url),
  };
}

export function buildCityMetadata(city: CatalogCity, siteUrl: string): SeoMetadata {
  return buildStaticMetadata({
    title: `Мастера в ${city.nameIn.ru}: ремонт, уборка, репетиторы | ${SITE_NAME}`,
    description: `Сантехники, электрики, ремонт техники и кондиционеров, уборка, сборка мебели, репетиторы в ${city.nameIn.ru}. Опишите задачу: подберём мастера и позвоним. Заявка бесплатная.`,
    path: cityPagePath(city.slug),
    siteUrl,
  });
}

/** Узел организации: остальные блоки ссылаются на него по @id. */
const organizationRef = (siteUrl: string) => ({
  "@type": "Organization",
  "@id": `${siteUrl}/#organization`,
  name: SITE_NAME,
  url: siteUrl,
});

function breadcrumbs(crumbs: { name: string; item: string }[]): Record<string, unknown> {
  return {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: crumbs.map((crumb, index) => ({
      "@type": "ListItem",
      position: index + 1,
      name: crumb.name,
      item: crumb.item,
    })),
  };
}

function faqPage(faq: FaqItem[]): Record<string, unknown> {
  return {
    "@context": "https://schema.org",
    "@type": "FAQPage",
    mainEntity: faq.map((item) => ({
      "@type": "Question",
      name: item.q,
      acceptedAnswer: { "@type": "Answer", text: item.a },
    })),
  };
}

export interface JsonLdParams {
  city: CatalogCity;
  category: CatalogCategory;
  specialists: SpecialistCard[];
  faq: FaqItem[];
  siteUrl: string;
}

/** JSON-LD: Service + BreadcrumbList + FAQPage, а при живых анкетах ещё ItemList. */
export function buildJsonLd(params: JsonLdParams): Record<string, unknown>[] {
  const { city, category, specialists, faq, siteUrl } = params;
  const url = `${siteUrl}${categoryPagePath(city.slug, category.slug)}`;
  const serviceName = serviceHeading(city, category);
  const { jobs } = serviceContent(category);

  // Service, а не LocalBusiness: у площадки нет офиса в каждом городе, а адрес и
  // координаты несуществующей точки поисковики считают обманом.
  const service: Record<string, unknown> = {
    "@context": "https://schema.org",
    "@type": "Service",
    name: serviceName,
    serviceType: category.name.ru,
    description: buildSeoDescription(city, category),
    url,
    areaServed: { "@type": "City", name: city.name.ru },
    provider: organizationRef(siteUrl),
  };
  if (jobs.length > 0) {
    service.hasOfferCatalog = {
      "@type": "OfferCatalog",
      name: "С чем обращаются",
      itemListElement: jobs.map((job) => ({
        "@type": "Offer",
        itemOffered: { "@type": "Service", name: job },
      })),
    };
  }

  const itemList = {
    "@context": "https://schema.org",
    "@type": "ItemList",
    name: `Мастера: ${serviceName}`,
    numberOfItems: specialists.length,
    itemListElement: specialists.map((specialist, index) => {
      const person: Record<string, unknown> = {
        "@type": "Person",
        name: specialist.name,
        jobTitle: category.name.ru,
      };
      if (specialist.bio) person.description = specialist.bio;
      if (specialist.city?.name_ru) {
        person.address = {
          "@type": "PostalAddress",
          addressLocality: specialist.city.name_ru,
        };
      }
      if (isUuid(specialist.id)) {
        person.url = `${siteUrl}${specialistPagePath(specialist.id)}`;
      }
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
  const crumbs = [
    { name: "Главная", item: siteUrl },
    { name: city.name.ru, item: `${siteUrl}${cityPagePath(city.slug)}` },
  ];
  if (withParent?.parent) {
    crumbs.push({
      name: withParent.parent.name.ru,
      item: `${siteUrl}${categoryPagePath(city.slug, withParent.parent.slug)}`,
    });
  }
  crumbs.push({ name: serviceName, item: url });

  return [
    service,
    ...(specialists.length > 0 ? [itemList] : []),
    breadcrumbs(crumbs),
    faqPage(faq),
  ];
}

/** JSON-LD страницы города: каталог услуг, крошки и вопросы. */
export function buildCityJsonLd(params: {
  city: CatalogCity;
  faq: FaqItem[];
  siteUrl: string;
}): Record<string, unknown>[] {
  const { city, faq, siteUrl } = params;
  const url = `${siteUrl}${cityPagePath(city.slug)}`;
  return [
    {
      "@context": "https://schema.org",
      "@type": "Service",
      name: `Мастера в ${city.nameIn.ru}`,
      serviceType: "Подбор мастеров",
      url,
      areaServed: { "@type": "City", name: city.name.ru },
      provider: organizationRef(siteUrl),
      hasOfferCatalog: {
        "@type": "OfferCatalog",
        name: `Услуги в ${city.nameIn.ru}`,
        itemListElement: ROOT_CATEGORIES.flatMap((root) => root.children).map((category) => ({
          "@type": "Offer",
          itemOffered: {
            "@type": "Service",
            name: serviceHeading(city, category),
            url: `${siteUrl}${categoryPagePath(city.slug, category.slug)}`,
          },
        })),
      },
    },
    breadcrumbs([
      { name: "Главная", item: siteUrl },
      { name: city.name.ru, item: url },
    ]),
    faqPage(faq),
  ];
}

/** JSON-LD главной: организация, сайт и FAQ. Поисковой строки с URL нет, SearchAction не объявляем. */
export function buildHomeJsonLd(siteUrl: string, faq: FaqItem[]): Record<string, unknown>[] {
  const telegramUrl = getTelegramUrl();
  return [
    {
      "@context": "https://schema.org",
      ...organizationRef(siteUrl),
      description:
        "Сервис поиска мастеров и репетиторов в Таджикистане. Человек описывает задачу, Profi TJ подбирает мастера и звонит. Сейчас сервис бесплатный для клиентов и мастеров.",
      logo: `${siteUrl}/brand/icon_512x512.png`,
      areaServed: CITIES.map((city) => ({ "@type": "City", name: city.name.ru })),
      ...(telegramUrl && { sameAs: [telegramUrl] }),
    },
    {
      "@context": "https://schema.org",
      "@type": "WebSite",
      "@id": `${siteUrl}/#website`,
      name: SITE_NAME,
      url: siteUrl,
      inLanguage: "ru-RU",
      publisher: { "@id": `${siteUrl}/#organization` },
    },
    faqPage(faq),
  ];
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
  const rating = ratingLabel(profile.rating_avg, profile.reviews_count);
  const rawBio = profile.bio ?? "";
  const bio = rawBio.length > 160 ? `${rawBio.slice(0, 157)}…` : rawBio;
  // Пустые части пропускаем: у новичка было «Имя:  Рейтинг 0.0, 0 отзывов».
  const facts = [
    rating ? `Рейтинг ${rating}, ${reviewsLabel(profile.reviews_count)}` : null,
    profile.completed_orders_count > 0 ? ordersLabel(profile.completed_orders_count) : null,
  ].filter(Boolean);
  return [
    bio
      ? `${profile.name}: ${bio}`
      : `${profile.name} — ${specialistServiceName(profile)} в ${specialistCityNameIn(profile)}.`,
    facts.length > 0 ? `${facts.join(", ")}.` : null,
    profile.is_verified_passport ? "Проверено." : null,
  ]
    .filter(Boolean)
    .join(" ");
}

export function buildSpecialistMetadata(params: {
  profile: SpecialistProfile;
  siteUrl: string;
}): SeoMetadata {
  const { profile, siteUrl } = params;
  const url = `${siteUrl}${specialistPagePath(profile.id)}`;
  const title = buildSpecialistTitle(profile);
  const description = buildSpecialistDescription(profile);
  const image = isAllowedMediaUrl(profile.avatar_url)
    ? { url: profile.avatar_url as string, alt: `Фото мастера ${profile.name}` }
    : ogImage(siteUrl);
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
      images: [image],
      type: "profile",
    },
    twitter: twitterCard(title, description, image.url),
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
    jobTitle: specialistServiceName(profile),
    url,
  };
  if (profile.bio) person.description = profile.bio;
  if (profile.city?.name_ru) {
    person.address = { "@type": "PostalAddress", addressLocality: profile.city.name_ru };
  }
  if (isAllowedMediaUrl(profile.avatar_url)) person.image = profile.avatar_url;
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

  return [person, breadcrumbs(crumbs)];
}
