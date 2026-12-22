import type { Metadata } from "next";
import Image from "next/image";
import Link from "next/link";
import { notFound } from "next/navigation";
import DemoNotice from "@/components/DemoNotice";
import Badge from "@/components/ui/Badge";
import { ButtonLink } from "@/components/ui/Button";
import { getSpecialist } from "@/lib/api";
import { findCategory, findCity } from "@/lib/catalog";
import { getSiteUrl, getTelegramUrl, isAllowedMediaUrl, isUuid } from "@/lib/config";
import { DEMO_SPECIALISTS } from "@/lib/demo-data";
import { experienceLabel, ordersLabel, priceUnitLabel, ratingLabel, reviewsLabel } from "@/lib/labels";
import {
  buildSpecialistJsonLd,
  buildSpecialistMetadata,
  categoryPagePath,
  serializeJsonLd,
  specialistPagePath,
} from "@/lib/seo";

interface PageParams {
  id: string;
}

function initials(name: string): string {
  return name
    .split(/\s+/)
    .slice(0, 2)
    .map((part) => part[0]?.toUpperCase() ?? "")
    .join("");
}

function formatDate(iso: string): string {
  const parsed = new Date(iso);
  if (Number.isNaN(parsed.getTime())) return "";
  return new Intl.DateTimeFormat("ru-RU", {
    day: "numeric",
    month: "long",
    year: "numeric",
  }).format(parsed);
}

/** Demo-анкеты prerender-ятся статически; реальные UUID бэкенда — по запросу. */
export function generateStaticParams(): PageParams[] {
  return DEMO_SPECIALISTS.map((specialist) => ({ id: specialist.id }));
}

// ISR (аудит M20): страница обновляется раз в час, а не заморожена навсегда.
export const revalidate = 3600;

export async function generateMetadata({
  params,
}: {
  params: Promise<PageParams>;
}): Promise<Metadata> {
  const { id } = await params;
  if (!isUuid(id)) return {};
  const { data, source } = await getSpecialist(id);
  if (!data) return {};
  return {
    ...buildSpecialistMetadata({ profile: data, siteUrl: getSiteUrl() }),
    // Демо-анкета вымышленная — не индексировать (аудит H4).
    ...(source === "demo" ? { robots: { index: false, follow: false } } : {}),
  };
}

export default async function SpecialistProfilePage({
  params,
}: {
  params: Promise<PageParams>;
}) {
  const { id } = await params;
  // Не-UUID в пути → 404: иначе id уходит в URL бэкенда (path traversal)
  // и плодит записи ISR-кэша (аудит W-M4).
  if (!isUuid(id)) {
    notFound();
  }
  const result = await getSpecialist(id);
  const profile = result.data;
  if (!profile) {
    // 404 от бэкенда или неизвестный demo-id → честный 404.
    // Сетевой сбой уже пробрасывается из getSpecialist как исключение.
    notFound();
  }

  const isDemo = result.source === "demo";
  const siteUrl = getSiteUrl();
  const telegramUrl = getTelegramUrl();
  // Person с рейтингом и отзывами — только для реальных анкет:
  // фейковые отзывы в разметке рискуют санкциями Google (аудит H4).
  const jsonLd = buildSpecialistJsonLd({ profile, siteUrl }).filter(
    (node) => !isDemo || node["@type"] !== "Person",
  );

  const city = profile.city?.slug ? findCity(profile.city?.slug) : undefined;
  const cityNameIn = city?.nameIn.ru ?? profile.city?.name_ru ?? "Таджикистане";
  const currentPath = specialistPagePath(profile.id);
  const rating = ratingLabel(profile.rating_avg, profile.reviews_count);

  const serviceCategories = profile.services.flatMap((service) => {
    const category = service.category_slug ? findCategory(service.category_slug) : undefined;
    return category ? [{ service, category }] : [];
  });

  return (
    <>
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: serializeJsonLd(jsonLd) }}
      />

      <div className="mx-auto max-w-4xl px-4 py-10 sm:px-6">
        {/* Хлебные крошки */}
        <nav aria-label="Хлебные крошки">
          <ol className="flex flex-wrap items-center gap-1.5 text-sm text-muted">
            <li>
              <Link href="/" className="hover:text-primary">
                Главная
              </Link>
            </li>
            {serviceCategories[0] && profile.city?.slug && (
              <>
                <li aria-hidden="true">/</li>
                <li>
                  <Link
                    href={categoryPagePath(profile.city?.slug, serviceCategories[0].category.slug)}
                    className="hover:text-primary"
                  >
                    {serviceCategories[0].category.name.ru} в {cityNameIn}
                  </Link>
                </li>
              </>
            )}
            <li aria-hidden="true">/</li>
            <li aria-current="page" className="font-medium text-navy">
              {profile.name}
            </li>
          </ol>
        </nav>

        {isDemo && (
          <div className="mt-6">
            <DemoNotice />
          </div>
        )}

        {/* Шапка анкеты */}
        <header className="mt-6 flex flex-col gap-4 sm:flex-row sm:items-start">
          {isAllowedMediaUrl(profile.avatar_url) && profile.avatar_url ? (
            <Image
              src={profile.avatar_url}
              alt={`Фото мастера ${profile.name}`}
              className="h-20 w-20 rounded-full object-cover"
              width={80}
              height={80}
            />
          ) : (
            <span
              aria-hidden="true"
              className="flex h-20 w-20 shrink-0 items-center justify-center rounded-full bg-primary-light text-xl font-bold text-primary"
            >
              {initials(profile.name)}
            </span>
          )}
          <div className="min-w-0">
            <h1 className="text-3xl font-bold tracking-tight text-navy">{profile.name}</h1>
            <p className="mt-1 text-muted">
              {profile.city?.name_ru ?? "Город не указан"} · {experienceLabel(profile.experience_years)}
            </p>
            <div className="mt-3 flex flex-wrap items-center gap-2">
              {profile.is_verified_passport ? (
                <Badge variant="verified" />
              ) : (
                <Badge variant="pending" />
              )}
              {isDemo && <Badge variant="demo" />}
              <span
                className={`inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-xs font-medium ${
                  profile.is_available
                    ? "bg-success-light text-success-text"
                    : "bg-slate-100 text-muted"
                }`}
              >
                {profile.is_available ? "Принимает заказы" : "Сейчас не принимает заказы"}
              </span>
            </div>
            <p className="mt-3 flex items-center gap-1.5 text-sm">
              <svg aria-hidden="true" viewBox="0 0 20 20" fill="currentColor" className="h-4 w-4 text-accent">
                <path
                  fillRule="evenodd"
                  d="M10.868 2.884c-.321-.772-1.415-.772-1.736 0l-1.83 4.401-4.753.381c-.833.067-1.171 1.107-.536 1.651l3.62 3.102-1.106 4.637c-.194.813.691 1.456 1.405 1.02L10 15.591l4.069 2.485c.713.436 1.598-.207 1.404-1.02l-1.106-4.637 3.62-3.102c.635-.544.297-1.584-.536-1.65l-4.752-.382-1.831-4.401z"
                  clipRule="evenodd"
                />
              </svg>
              {rating && <span className="font-semibold tabular-nums text-navy">{rating}</span>}
              <span className="text-muted">
                {rating ? reviewsLabel(profile.reviews_count) : "Пока нет отзывов"}
                {profile.completed_orders_count > 0 &&
                  ` · ${ordersLabel(profile.completed_orders_count)}`}
              </span>
            </p>
          </div>
        </header>

        {/* О мастере */}
        <section aria-labelledby="about-heading" className="mt-8">
          <h2 id="about-heading" className="text-xl font-bold text-navy">
            О мастере
          </h2>
          {profile.bio ? (
            <p className="mt-3 whitespace-pre-line text-navy">{profile.bio}</p>
          ) : (
            <p className="mt-3 text-sm text-muted">Мастер пока не рассказал о себе.</p>
          )}
        </section>

        {/* Услуги и цены */}
        {profile.services.length > 0 && (
          <section aria-labelledby="services-heading" className="mt-8">
            <h2 id="services-heading" className="text-xl font-bold text-navy">
              Услуги и цены
            </h2>
            <ul className="mt-4 divide-y divide-line rounded-xl border border-line bg-white">
              {profile.services.map((service) => {
                const category = service.category_slug
                  ? findCategory(service.category_slug)
                  : undefined;
                return (
                  <li
                    key={service.category_id}
                    className="flex items-baseline justify-between gap-3 px-5 py-3"
                  >
                    <span className="text-navy">{category?.name.ru ?? "Услуга"}</span>
                    <span className="whitespace-nowrap font-semibold tabular-nums text-navy">
                      от {Number(service.price_from_tjs)} сомони{" "}
                      <span className="font-normal text-muted">
                        {priceUnitLabel(service.price_unit)}
                      </span>
                    </span>
                  </li>
                );
              })}
            </ul>
            <p className="mt-2 text-xs text-muted">
              Цены указаны мастером «от» и зависят от объёма работ. Точную стоимость мастер
              называет в отклике на вашу заявку.
            </p>
          </section>
        )}

        {/* Портфолио */}
        {profile.portfolio.filter((item) => isAllowedMediaUrl(item.url)).length > 0 && (
          <section aria-labelledby="portfolio-heading" className="mt-8">
            <h2 id="portfolio-heading" className="text-xl font-bold text-navy">
              Портфолио
            </h2>
            <div className="mt-4 grid grid-cols-2 gap-3 sm:grid-cols-3">
              {profile.portfolio
                .filter((item) => isAllowedMediaUrl(item.url))
                .map((item) => (
                  <Image
                    key={item.id}
                    src={item.url}
                    alt={`Работа мастера ${profile.name}`}
                    className="aspect-square w-full rounded-xl border border-line object-cover"
                    width={400}
                    height={400}
                    loading="lazy"
                    decoding="async"
                  />
                ))}
            </div>
          </section>
        )}

        {/* Отзывы */}
        <section aria-labelledby="reviews-heading" className="mt-8">
          <h2 id="reviews-heading" className="text-xl font-bold text-navy">
            Отзывы ({profile.reviews_count})
          </h2>
          {profile.reviews.length > 0 ? (
            <ul className="mt-4 flex flex-col gap-3">
              {profile.reviews.map((review) => (
                <li key={review.id} className="rounded-xl border border-line bg-white p-5">
                  <div className="flex items-center justify-between gap-3">
                    <span className="flex items-center gap-1 font-semibold text-navy">
                      <svg aria-hidden="true" viewBox="0 0 20 20" fill="currentColor" className="h-4 w-4 text-accent">
                        <path
                          fillRule="evenodd"
                          d="M10.868 2.884c-.321-.772-1.415-.772-1.736 0l-1.83 4.401-4.753.381c-.833.067-1.171 1.107-.536 1.651l3.62 3.102-1.106 4.637c-.194.813.691 1.456 1.405 1.02L10 15.591l4.069 2.485c.713.436 1.598-.207 1.404-1.02l-1.106-4.637 3.62-3.102c.635-.544.297-1.584-.536-1.65l-4.752-.382-1.831-4.401z"
                          clipRule="evenodd"
                        />
                      </svg>
                      {review.rating.toFixed(1)}
                    </span>
                    <span className="text-sm text-muted">{formatDate(review.created_at)}</span>
                  </div>
                  {review.comment && <p className="mt-2 text-navy">{review.comment}</p>}
                  <p className="mt-2 text-sm text-muted">{review.client_name}</p>
                </li>
              ))}
            </ul>
          ) : (
            <p className="mt-3 text-sm text-muted">Отзывов пока нет.</p>
          )}
        </section>

        {/* Жалоба (гость, без авторизации) */}
        <p className="mt-6 text-sm text-muted">
          Нашли неточность или подозрение на мошенничество?{" "}
          <Link
            href={`/report?type=user&id=${encodeURIComponent(profile.id)}`}
            className="font-semibold text-primary underline"
          >
            Пожаловаться на анкету
          </Link>
          . Жалоба отправляется без регистрации, её рассматривает администрация.
        </p>

        {/* CTA */}
        <section className="mt-10 rounded-2xl bg-primary-light p-8">
          <h2 className="text-xl font-bold text-navy">
            Хотите заказать у мастера {profile.name}?
          </h2>
          <p className="mt-2 max-w-2xl text-sm text-muted">
            Приём заявок откроется вместе с запуском сервиса и мобильного приложения Profi TJ.
            {telegramUrl ? (
              <>
                {" "}
                Напишите нам в Telegram: поможем связаться с проверенным усто уже сейчас.{" "}
                <a
                  href={telegramUrl}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="font-semibold text-primary underline"
                >
                  Telegram Profi TJ
                </a>
                .
              </>
            ) : (
              <> Следите за обновлениями: мы скоро откроемся.</>
            )}
          </p>
          <div className="mt-4 flex flex-wrap gap-3">
            <ButtonLink href="/master" variant="accent">
              Я мастер: хочу получать заказы
            </ButtonLink>
            {profile.city?.slug && serviceCategories[0] && (
              <ButtonLink
                href={categoryPagePath(profile.city?.slug, serviceCategories[0].category.slug)}
                variant="outline"
              >
                Другие мастера: {serviceCategories[0].category.name.ru}
              </ButtonLink>
            )}
          </div>
        </section>

        <p className="mt-10 text-xs text-muted">
          Profi TJ: информационная площадка для поиска мастеров. Работы выполняет сам мастер.
          Контакты мастера открываются после обмена в приложении. Страница: {siteUrl}
          {currentPath}
        </p>
      </div>
    </>
  );
}