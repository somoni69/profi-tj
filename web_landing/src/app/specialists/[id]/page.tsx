import type { Metadata } from "next";
import Image from "next/image";
import Link from "next/link";
import { notFound } from "next/navigation";
import Breadcrumbs from "@/components/Breadcrumbs";
import ClientRequestForm from "@/components/ClientRequestForm";
import StarIcon from "@/components/StarIcon";
import DemoNotice from "@/components/DemoNotice";
import Badge from "@/components/ui/Badge";
import { ButtonLink } from "@/components/ui/Button";
import { getSpecialist } from "@/lib/api";
import { findCategory, findCity } from "@/lib/catalog";
import { getApiBaseUrl, getSiteUrl, getTelegramUrl, isAllowedMediaUrl, isUuid } from "@/lib/config";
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
  // С настоящим API демо-id там нет: это 12 лишних запросов с ответом 404
  // из лимита 60/мин на каждой сборке.
  if (getApiBaseUrl()) return [];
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
  const { data, source } = await getSpecialist(id);
  if (!data) return { title: "Анкета не найдена | Profi TJ" };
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
  const rating = ratingLabel(profile.rating_avg, profile.reviews_count);

  const serviceCategories = profile.services.flatMap((service) => {
    const category = service.category_slug ? findCategory(service.category_slug) : undefined;
    return category ? [{ service, category }] : [];
  });

  // Заявку можно принять, только если город и услуга мастера есть в каталоге сайта.
  const canRequest = city !== undefined && serviceCategories.length > 0;

  return (
    <>
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: serializeJsonLd(jsonLd) }}
      />

      <div className="mx-auto max-w-7xl px-4 pb-20 pt-4 sm:px-6">
        <Breadcrumbs
          items={[
            { label: "Главная", href: "/" },
            ...(serviceCategories[0] && profile.city?.slug
              ? [
                  {
                    label: `${serviceCategories[0].category.name.ru} в ${cityNameIn}`,
                    href: categoryPagePath(profile.city.slug, serviceCategories[0].category.slug),
                  },
                ]
              : []),
            { label: profile.name },
          ]}
        />

        {isDemo && (
          <div className="mt-6">
            <DemoNotice />
          </div>
        )}

        <div className="mt-8 grid items-start gap-10 lg:grid-cols-[minmax(0,1fr)_20rem]">
          <div className="min-w-0">
        {/* Шапка анкеты */}
        <header className="flex flex-col gap-5 sm:flex-row sm:items-center">
          {isAllowedMediaUrl(profile.avatar_url) && profile.avatar_url ? (
            <Image
              src={profile.avatar_url}
              alt={`Фото мастера ${profile.name}`}
              className="h-24 w-24 rounded-3xl object-cover"
              width={96}
              height={96}
            />
          ) : (
            <span
              aria-hidden="true"
              className="flex h-24 w-24 shrink-0 items-center justify-center rounded-3xl bg-surface text-2xl font-semibold text-navy"
            >
              {initials(profile.name)}
            </span>
          )}
          <div className="min-w-0">
            <h1 className="text-balance text-4xl font-semibold tracking-[-0.025em] text-navy">{profile.name}</h1>
            <p className="mt-1 text-muted">
              {profile.city?.name_ru ?? "Город не указан"} · {experienceLabel(profile.experience_years)}
            </p>
            <div className="mt-3 flex flex-wrap items-center gap-2">
              {profile.is_verified_passport && <Badge variant="verified" />}
              {isDemo && <Badge variant="demo" />}
              <span
                className={`inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-xs font-medium ${
                  profile.is_available
                    ? "bg-success-light text-success-text"
                    : "bg-surface text-muted"
                }`}
              >
                {profile.is_available ? "Принимает заказы" : "Сейчас не принимает заказы"}
              </span>
            </div>
            {/* На телефоне блок с заявкой стоит под отзывами: до него ещё листать. */}
            {canRequest && (
              <ButtonLink href="#request" size="lg" className="mt-5 lg:hidden">
                Оставить заявку
              </ButtonLink>
            )}
          </div>
        </header>

        {/* О мастере */}
        <section aria-labelledby="about-heading" className="mt-10 border-t border-line pt-8">
          <h2 id="about-heading" className="text-2xl font-semibold tracking-tight text-navy">
            О мастере
          </h2>
          {profile.bio ? (
            <p className="mt-3 max-w-prose whitespace-pre-line leading-relaxed text-navy">{profile.bio}</p>
          ) : (
            <p className="mt-3 text-sm text-muted">Мастер пока не рассказал о себе.</p>
          )}
        </section>

        {/* Услуги и цены */}
        {profile.services.length > 0 && (
          <section aria-labelledby="services-heading" className="mt-10 border-t border-line pt-8">
            <h2 id="services-heading" className="text-2xl font-semibold tracking-tight text-navy">
              Услуги и цены
            </h2>
            <ul className="mt-3 divide-y divide-line">
              {profile.services.map((service) => {
                const category = service.category_slug
                  ? findCategory(service.category_slug)
                  : undefined;
                return (
                  <li
                    key={service.category_id}
                    className="flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1 py-3.5"
                  >
                    <span className="text-navy">{category?.name.ru ?? "Услуга"}</span>
                    <span className="whitespace-nowrap font-semibold text-navy">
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
              Цены указаны мастером «от» и зависят от объёма работ. Точную цену назовём по
              телефону после вашей заявки.
            </p>
          </section>
        )}

        {/* Портфолио */}
        {profile.portfolio.filter((item) => isAllowedMediaUrl(item.url)).length > 0 && (
          <section aria-labelledby="portfolio-heading" className="mt-10 border-t border-line pt-8">
            <h2 id="portfolio-heading" className="text-2xl font-semibold tracking-tight text-navy">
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
        <section aria-labelledby="reviews-heading" className="mt-10 border-t border-line pt-8">
          <h2 id="reviews-heading" className="text-2xl font-semibold tracking-tight text-navy">
            Отзывы ({profile.reviews_count})
          </h2>
          {profile.reviews.length > 0 ? (
            <ul className="mt-3 divide-y divide-line">
              {profile.reviews.map((review) => (
                <li key={review.id} className="py-4">
                  <div className="flex items-center justify-between gap-3">
                    <span className="flex items-center gap-1 font-semibold text-navy">
                      <StarIcon />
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
        <p className="mt-10 border-t border-line pt-6 text-sm text-muted">
          Нашли неточность или подозрение на мошенничество?{" "}
          <Link
            href={`/report?type=user&id=${encodeURIComponent(profile.id)}`}
            className="font-semibold text-primary underline"
          >
            Пожаловаться на анкету
          </Link>
          . Жалоба отправляется без регистрации, её рассматривает администрация.
        </p>
          </div>

          <aside className="rounded-3xl bg-surface p-6 lg:sticky lg:top-24">
            <p className="flex items-center gap-2">
              <StarIcon className="h-6 w-6" />
              {rating && (
                <span className="text-3xl font-semibold tabular-nums text-navy">{rating}</span>
              )}
              <span className="text-sm text-muted">
                {rating ? reviewsLabel(profile.reviews_count) : "Пока нет отзывов"}
              </span>
            </p>
            {profile.completed_orders_count > 0 && (
              <p className="mt-1 text-sm text-muted">{ordersLabel(profile.completed_orders_count)}</p>
            )}

            <h2 className="mt-6 border-t border-line pt-5 text-lg font-semibold tracking-tight text-navy">
              Хотите заказать у мастера {profile.name}?
            </h2>
            <p className="mt-2 text-sm leading-relaxed text-muted">
              {canRequest
                ? "Напишите, что нужно сделать. Мы свяжемся с мастером и позвоним вам."
                : "Мастер ещё не указал город или услуги. Оставьте общую заявку и впишите в неё его имя: мы свяжемся с ним и позвоним вам."}
              {telegramUrl && (
                <>
                  {" "}
                  Или напишите в{" "}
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
              )}
            </p>
            <div className="mt-5 flex flex-col gap-2">
              <ButtonLink href={canRequest ? "#request" : "/#request"}>Оставить заявку</ButtonLink>
              <ButtonLink href="/master" variant="accent">
                Я мастер: хочу получать заказы
              </ButtonLink>
            </div>
            <p className="mt-4 text-xs leading-relaxed text-muted">
              Profi TJ: информационная площадка для поиска мастеров. Работы выполняет сам мастер.
            </p>
          </aside>
        </div>

        {canRequest && (
          <section
            id="request"
            aria-labelledby="request-heading"
            className="mt-12 grid scroll-mt-24 items-center gap-8 rounded-3xl bg-sky p-5 sm:p-8 lg:grid-cols-2 lg:gap-14 lg:p-12"
          >
            <div>
              <h2
                id="request-heading"
                className="text-balance text-3xl font-bold leading-[1.05] tracking-[-0.035em] text-navy sm:text-5xl"
              >
                Расскажите, что нужно
              </h2>
              <p className="mt-4 max-w-md text-lg leading-relaxed text-navy">
                Мастер: {profile.name}, {city.name.ru}
              </p>
            </div>
            {/* Имя мастера уходит вместе с заявкой: иначе администратор не узнает, кого выбрали. */}
            <ClientRequestForm
              citySlug={city.slug}
              categorySlug={
                serviceCategories.length === 1 ? serviceCategories[0].category.slug : undefined
              }
              services={[
                {
                  label: "Услуги мастера",
                  options: serviceCategories.map(({ category }) => ({
                    slug: category.slug,
                    name: category.name.ru,
                  })),
                },
              ]}
              note={`Клиент выбрал мастера: ${profile.name}, анкета ${specialistPagePath(profile.id)}`}
            />
          </section>
        )}
      </div>
    </>
  );
}
