import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import Breadcrumbs from "@/components/Breadcrumbs";
import ClientRequestForm from "@/components/ClientRequestForm";
import Faq from "@/components/Faq";
import DemoNotice from "@/components/DemoNotice";
import { ButtonLink } from "@/components/ui/Button";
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
import {
  buildJsonLd,
  buildSeoMetadata,
  categoryPagePath,
  cityPagePath,
  serializeJsonLd,
} from "@/lib/seo";
import { serviceContent, serviceFaq, serviceHeading } from "@/lib/service-content";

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

const SECTION_HEADING = "text-3xl font-bold tracking-[-0.03em] text-navy sm:text-4xl";
const PILL =
  "flex min-h-11 items-center rounded-xl bg-surface px-4 py-2 text-[0.95rem] font-medium leading-tight text-navy transition-colors hover:bg-navy hover:text-white";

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
  const content = serviceContent(category);
  const faq = serviceFaq(city, category);
  const jsonLd = buildJsonLd({
    city,
    category,
    specialists: isDemo ? [] : specialists,
    faq,
    siteUrl,
  });

  const siblings = parent
    ? parent.children.filter((child) => child.slug !== category.slug)
    : ROOT_CATEGORIES.filter((root) => root.slug !== category.slug);
  const otherCities = CITIES.filter((other) => other.slug !== city.slug);

  const Room = ROOM_BY_CATEGORY[category.slug] ?? ROOM_BY_CATEGORY[(parent ?? category).slug];

  const serviceName = serviceHeading(city, category);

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
            { label: city.name.ru, href: cityPagePath(city.slug) },
            ...(parent
              ? [{ label: parent.name.ru, href: categoryPagePath(city.slug, parent.slug) }]
              : []),
            { label: serviceName },
          ]}
        />

        <header className="mt-8 grid items-center gap-10 lg:grid-cols-[minmax(0,7fr)_minmax(0,5fr)]">
          <div>
            <h1 className="max-w-3xl text-balance break-words text-4xl font-extrabold leading-[0.98] tracking-[-0.04em] text-navy sm:text-6xl">
              {serviceName}
            </h1>
            <p className="mt-5 max-w-2xl text-pretty text-lg leading-relaxed text-muted">
              Опишите задачу: подберём мастера и позвоним. Заявка бесплатная.
            </p>
            {city.districts.length > 0 && (
              <p className="mt-3 text-sm text-muted">
                Районы: {city.districts.map((district) => district.name.ru).join(", ")}
              </p>
            )}
            <ButtonLink href="#request" size="lg" className="mt-7 max-lg:hidden">
              Оставить заявку
            </ButtonLink>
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
              {category.name.ru}, {city.name.ru}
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

        <section aria-labelledby="jobs-heading" className="mt-16 sm:mt-20">
          <h2 id="jobs-heading" className={SECTION_HEADING}>
            {category.children.length > 0 ? "Выберите услугу" : "С чем обращаются"}
          </h2>
          {category.children.length > 0 ? (
            <ul className="mt-6 flex flex-wrap gap-2">
              {category.children.map((child) => (
                <li key={child.slug}>
                  <Link href={categoryPagePath(city.slug, child.slug)} className={PILL}>
                    {serviceContent(child).heading}
                  </Link>
                </li>
              ))}
            </ul>
          ) : (
            <ul className="mt-6 grid gap-x-10 sm:grid-cols-2">
              {content.jobs.map((job) => (
                <li
                  key={job}
                  className="flex gap-3 border-b border-line py-3.5 text-lg leading-snug text-navy"
                >
                  <span aria-hidden="true" className="mt-2 h-2 w-2 shrink-0 rounded-full bg-primary" />
                  {job}
                </li>
              ))}
            </ul>
          )}
        </section>

        <section aria-labelledby="specialists-heading" className="mt-16 sm:mt-20">
          <h2 id="specialists-heading" className={SECTION_HEADING}>
            Анкеты мастеров
          </h2>
          <div className="mt-6 flex flex-col gap-4">
            {isDemo && specialists.length > 0 && <DemoNotice />}
            {specialists.length > 0 ? (
              <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
                {specialists.map((specialist) => (
                  <SpecialistCard key={specialist.id} specialist={specialist} isDemo={isDemo} />
                ))}
              </div>
            ) : (
              <>
                <p className="max-w-2xl leading-relaxed text-muted">
                  Анкет в категории «{category.name.ru}» в {city.nameIn.ru} пока нет. Оставьте
                  заявку: поищем мастера и позвоним. Вы сами мастер? Станьте первым.
                </p>
                <div className="flex flex-wrap gap-3">
                  <ButtonLink href="#request" size="lg">
                    Оставить заявку
                  </ButtonLink>
                  <ButtonLink href="/master" size="lg" variant="outline">
                    Оставить анкету мастера
                  </ButtonLink>
                </div>
              </>
            )}
            {specialistsResult.truncated && (
              <TruncationNotice truncation={specialistsResult.truncated} />
            )}
          </div>
        </section>

        <section aria-labelledby="faq-heading" className="mt-16 sm:mt-20">
          <h2 id="faq-heading" className={SECTION_HEADING}>
            Частые вопросы
          </h2>
          <div className="mt-6 max-w-4xl">
            <Faq items={faq} />
          </div>
        </section>

        <section aria-labelledby="related-categories" className="mt-16">
          <h2 id="related-categories" className="text-xl font-semibold tracking-tight text-navy">
            Смежные услуги в {city.nameIn.ru}
          </h2>
          <ul className="mt-4 flex flex-wrap gap-2">
            {siblings.map((sibling) => (
              <li key={sibling.slug}>
                <Link
                  href={categoryPagePath(city.slug, sibling.slug)}
                  className={PILL}
                >
                  {serviceHeading(city, sibling)}
                </Link>
              </li>
            ))}
          </ul>
        </section>

        <section aria-labelledby="other-cities" className="mt-10">
          <h2 id="other-cities" className="text-xl font-semibold tracking-tight text-navy">
            {content.heading} в других городах
          </h2>
          <ul className="mt-4 flex flex-wrap gap-2">
            {otherCities.map((other) => (
              <li key={other.slug}>
                <Link
                  href={categoryPagePath(other.slug, category.slug)}
                  className={PILL}
                >
                  {serviceHeading(other, category)}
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
