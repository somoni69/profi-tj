import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import Breadcrumbs from "@/components/Breadcrumbs";
import ClientRequestForm from "@/components/ClientRequestForm";
import DemoNotice from "@/components/DemoNotice";
import { ROOM_BY_CATEGORY } from "@/components/house/rooms";
import SpecialistCard from "@/components/SpecialistCard";
import TruncationNotice from "@/components/TruncationNotice";
import { getCategoryPageSpecialists } from "@/lib/api";
import {
  CITIES,
  ROOT_CATEGORIES,
  allCategories,
  findCategoryWithParent,
  findCity,
} from "@/lib/catalog";
import { getSiteUrl, getTelegramUrl } from "@/lib/config";
import { buildJsonLd, buildSeoMetadata, categoryPagePath, serializeJsonLd } from "@/lib/seo";

interface PageParams {
  city: string;
  categorySlug: string;
}

/** Все города × все категории (корневые + подкатегории) = статические SEO-страницы. */
export function generateStaticParams(): PageParams[] {
  return CITIES.flatMap((city) =>
    allCategories().map((category) => ({ city: city.slug, categorySlug: category.slug })),
  );
}

/** Неизвестные слаги → 404. */
export const dynamicParams = false;

// ISR (аудит M20): новые мастера/цены появляются без редеплоя, раз в час.
export const revalidate = 3600;

function resolve(params: PageParams) {
  const city = findCity(params.city);
  const found = findCategoryWithParent(params.categorySlug);
  if (!city || !found) return null;
  return { city, category: found.category, parent: found.parent };
}

export async function generateMetadata({
  params,
}: {
  params: Promise<PageParams>;
}): Promise<Metadata> {
  const resolved = resolve(await params);
  if (!resolved) return {};
  return buildSeoMetadata({ ...resolved, siteUrl: getSiteUrl() });
}

export default async function CategoryCityPage({ params }: { params: Promise<PageParams> }) {
  const resolved = resolve(await params);
  if (!resolved) notFound();
  const { city, category, parent } = resolved;

  const siteUrl = getSiteUrl();
  const telegramUrl = getTelegramUrl();
  const specialistsResult = await getCategoryPageSpecialists(city.slug, category.slug);
  const specialists = specialistsResult.data;
  const isDemo = specialistsResult.source === "demo";

  // Демо-мастера — вымышленные: в JSON-LD (Person + aggregateRating) их
  // не отдаём, иначе поисковик индексирует фейковые рейтинги (аудит H4).
  const jsonLd = buildJsonLd({
    city,
    category,
    specialists: isDemo ? [] : specialists,
    siteUrl,
  });

  const siblings = parent
    ? parent.children.filter((child) => child.slug !== category.slug)
    : ROOT_CATEGORIES.filter((root) => root.slug !== category.slug);
  const otherCities = CITIES.filter((other) => other.slug !== city.slug);

  const Room = ROOM_BY_CATEGORY[category.slug] ?? ROOM_BY_CATEGORY[(parent ?? category).slug];

  const serviceName = `${category.name.ru} в ${city.nameIn.ru}`;

  return (
    <>
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: serializeJsonLd(jsonLd) }}
      />

      <div className="mx-auto max-w-7xl px-4 pb-20 pt-8 sm:px-6">
        <Breadcrumbs
          items={[
            { label: "Главная", href: "/" },
            ...(parent
              ? [{ label: parent.name.ru, href: categoryPagePath(city.slug, parent.slug) }]
              : []),
            { label: serviceName },
          ]}
        />

        <header className="mt-8 grid items-center gap-10 lg:grid-cols-[minmax(0,7fr)_minmax(0,5fr)]">
          <div>
          <h1 className="max-w-3xl text-balance text-4xl font-bold leading-[1.02] tracking-[-0.035em] text-navy sm:text-5xl">
            {serviceName}
          </h1>
          <p className="mt-4 max-w-2xl text-pretty text-lg leading-relaxed text-muted">
            Сравнивайте рейтинги, отзывы по завершённым заказам и проверку паспорта. Для вас
            всё бесплатно: и поиск, и заявка.
          </p>
          {city.districts.length > 0 && (
            <p className="mt-3 text-sm text-muted">
              Районы: {city.districts.map((district) => district.name.ru).join(", ")}
            </p>
          )}
          </div>
          {Room && (
            <div className="border-8 border-navy max-lg:hidden">
              <Room citySlug={city.slug} />
            </div>
          )}
        </header>

        <section
          id="request"
          aria-labelledby="request-heading"
          className="mt-12 grid scroll-mt-20 items-center gap-8 rounded-3xl bg-sky p-4 sm:p-8 lg:grid-cols-2 lg:gap-14 lg:p-12"
        >
          <div className="max-lg:px-1 max-lg:pt-3">
            <h2
              id="request-heading"
              className="text-balance text-3xl font-bold leading-[1.05] tracking-[-0.035em] text-navy sm:text-5xl"
            >
              Расскажите, что нужно
            </h2>
            <p className="mt-4 max-w-md text-lg leading-relaxed text-navy">
              {category.name.ru}, {city.name.ru}. Подберём мастера и позвоним вам.
            </p>
            {telegramUrl && (
              <p className="mt-3 text-navy">
                Удобнее писать?{" "}
                <a
                  href={telegramUrl}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="font-semibold text-primary underline"
                >
                  Telegram Profi TJ
                </a>
              </p>
            )}
          </div>
          <ClientRequestForm citySlug={city.slug} categorySlug={category.slug} />
        </section>

        <section aria-labelledby="specialists-heading" className="mt-16">
          <h2 id="specialists-heading" className="text-2xl font-semibold tracking-tight text-navy sm:text-3xl">
            Анкеты мастеров
          </h2>
          <div className="mt-6 flex flex-col gap-4">
            {isDemo && specialists.length > 0 && <DemoNotice />}
            {specialists.length > 0 ? (
              <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
                {specialists.map((specialist) => (
                  <SpecialistCard key={specialist.id} specialist={specialist} isDemo={isDemo} />
                ))}
              </div>
            ) : (
              <p className="max-w-2xl leading-relaxed text-muted">
                Анкет в категории «{category.name.ru}» в {city.nameIn.ru} пока нет: сервис
                запускается. Вы мастер?{" "}
                <Link href="/master" className="font-semibold text-primary underline">
                  Оставьте анкету
                </Link>{" "}
                и станьте первым.
              </p>
            )}
            {specialistsResult.truncated && (
              <TruncationNotice truncation={specialistsResult.truncated} />
            )}
          </div>
        </section>
        <section aria-labelledby="related-categories" className="mt-16 border-t border-line pt-8">
          <h2 id="related-categories" className="text-xl font-semibold tracking-tight text-navy">
            Смежные услуги в {city.nameIn.ru}
          </h2>
          <ul className="mt-4 flex flex-wrap gap-2">
            {siblings.map((sibling) => (
              <li key={sibling.slug}>
                <Link
                  href={categoryPagePath(city.slug, sibling.slug)}
                  className="inline-block rounded-lg border border-line px-3.5 py-2 text-sm text-navy transition-colors hover:border-primary hover:bg-primary-light hover:text-primary"
                >
                  {sibling.name.ru} в {city.nameIn.ru}
                </Link>
              </li>
            ))}
          </ul>
        </section>

        <section aria-labelledby="other-cities" className="mt-10 border-t border-line pt-8">
          <h2 id="other-cities" className="text-xl font-semibold tracking-tight text-navy">
            {category.name.ru} в других городах
          </h2>
          <ul className="mt-4 flex flex-wrap gap-2">
            {otherCities.map((other) => (
              <li key={other.slug}>
                <Link
                  href={categoryPagePath(other.slug, category.slug)}
                  className="inline-block rounded-lg border border-line px-3.5 py-2 text-sm text-navy transition-colors hover:border-primary hover:bg-primary-light hover:text-primary"
                >
                  {category.name.ru} в {other.nameIn.ru}
                </Link>
              </li>
            ))}
          </ul>
        </section>

        <p className="mt-10 text-sm text-muted">
          Profi TJ: информационная площадка для поиска мастеров. Работы выполняет сам мастер.
        </p>
      </div>
    </>
  );
}
