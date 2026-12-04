import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import DemoNotice from "@/components/DemoNotice";
import SpecialistCard from "@/components/SpecialistCard";
import TruncationNotice from "@/components/TruncationNotice";
import Badge from "@/components/ui/Badge";
import { ButtonLink } from "@/components/ui/Button";
import { getSpecialists } from "@/lib/api";
import {
  CITIES,
  ROOT_CATEGORIES,
  allCategories,
  findCategoryWithParent,
  findCity,
  leadPriceFrom,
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

const ORDER_STEPS = [
  {
    title: "Опишите задачу",
    text: "Что нужно сделать, район и удобное время. Например: «Починить стиральную машину, Сино, сегодня вечером».",
  },
  {
    title: "Получите отклики",
    text: "Мастера этой категории в вашем городе получат заявку и предложат цену и сроки.",
  },
  {
    title: "Выберите усто",
    text: "Сравните рейтинги, отзывы и бейдж «Паспорт проверен», затем договоритесь с лучшим.",
  },
];

export default async function CategoryCityPage({ params }: { params: Promise<PageParams> }) {
  const resolved = resolve(await params);
  if (!resolved) notFound();
  const { city, category, parent } = resolved;

  const siteUrl = getSiteUrl();
  const telegramUrl = getTelegramUrl();
  const specialistsResult = await getSpecialists({
    citySlug: city.slug,
    categorySlug: category.slug,
    sort: "rating",
  });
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

  const serviceName = `${category.name.ru} в ${city.nameIn.ru}`;
  const currentPath = categoryPagePath(city.slug, category.slug);

  return (
    <>
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: serializeJsonLd(jsonLd) }}
      />

      <div className="mx-auto max-w-6xl px-4 py-10 sm:px-6">
        {/* Хлебные крошки */}
        <nav aria-label="Хлебные крошки">
          <ol className="flex flex-wrap items-center gap-1.5 text-sm text-muted">
            <li>
              <Link href="/" className="hover:text-primary">
                Главная
              </Link>
            </li>
            {parent && (
              <>
                <li aria-hidden="true">/</li>
                <li>
                  <Link
                    href={categoryPagePath(city.slug, parent.slug)}
                    className="hover:text-primary"
                  >
                    {parent.name.ru}
                  </Link>
                </li>
              </>
            )}
            <li aria-hidden="true">/</li>
            <li aria-current="page" className="font-medium text-navy">
              {category.name.ru} в {city.nameIn.ru}
            </li>
          </ol>
        </nav>

        <header className="mt-6">
          <h1 className="text-3xl font-bold tracking-tight text-navy sm:text-4xl">{serviceName}</h1>
          <p className="mt-3 max-w-2xl text-muted">
            Подборка мастеров «{category.name.ru}» в {city.nameIn.ru}
            {city.districts.length > 0 && (
              <>
                {" "}
                по районам: {city.districts.map((district) => district.name.ru).join(", ")}
              </>
            )}
            . Сравнивайте рейтинги, отзывы по реальным заказам и бейдж{" "}
            <Badge variant="verified" />. Отклик мастера стоит от {leadPriceFrom(category)}{" "}
            сомони, для заказчика поиск бесплатный.
          </p>
        </header>

        {/* Анкеты */}
        <section aria-labelledby="specialists-heading" className="mt-8">
          <h2 id="specialists-heading" className="text-xl font-bold text-navy">
            Анкеты мастеров
          </h2>
          <div className="mt-4 flex flex-col gap-4">
            {isDemo && specialists.length > 0 && <DemoNotice />}
            {specialists.length > 0 ? (
              <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
                {specialists.map((specialist) => (
                  <SpecialistCard key={specialist.id} specialist={specialist} isDemo={isDemo} />
                ))}
              </div>
            ) : (
              <p className="rounded-xl border border-line bg-slate-50 p-6 text-sm text-muted">
                В {city.nameIn.ru} пока нет анкет в категории «{category.name.ru}». Сервис
                запускается, первые мастера уже проходят проверку паспорта. Вы мастер?{" "}
                <Link href="/master" className="font-semibold text-primary underline">
                  Оставьте анкету мастера
                </Link>
                .
              </p>
            )}
            {specialistsResult.truncated && (
              <TruncationNotice truncation={specialistsResult.truncated} />
            )}
          </div>
        </section>

        {/* Как заказать */}
        <section aria-labelledby="how-to-order" className="mt-12">
          <h2 id="how-to-order" className="text-xl font-bold text-navy">
            Как заказать {category.name.ru.toLowerCase()} в {city.nameIn.ru}
          </h2>
          <ol className="mt-4 grid gap-4 sm:grid-cols-3">
            {ORDER_STEPS.map((step, index) => (
              <li key={step.title} className="rounded-xl border border-line bg-white p-5">
                <span
                  aria-hidden="true"
                  className="flex h-8 w-8 items-center justify-center rounded-full bg-primary text-sm font-bold text-white"
                >
                  {index + 1}
                </span>
                <h3 className="mt-3 font-semibold text-navy">{step.title}</h3>
                <p className="mt-1.5 text-sm text-muted">{step.text}</p>
              </li>
            ))}
          </ol>
        </section>

        {/* CTA заявки */}
        <section className="mt-12 rounded-2xl bg-primary-light p-8">
          <h2 className="text-xl font-bold text-navy">
            Нужен мастер «{category.name.ru}» в {city.nameIn.ru}?
          </h2>
          <p className="mt-2 max-w-2xl text-sm text-muted">
            Приём заявок откроется вместе с запуском сервиса и мобильного приложения Profi TJ.
            {telegramUrl ? (
              <>
                {" "}
                Напишите нам в Telegram: поможем найти проверенного усто уже сейчас.{" "}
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
            <ButtonLink href="/#categories" variant="outline">
              Другие категории
            </ButtonLink>
          </div>
        </section>

        {/* Перелинковка */}
        <section aria-labelledby="related-categories" className="mt-12">
          <h2 id="related-categories" className="text-lg font-bold text-navy">
            Смежные услуги в {city.nameIn.ru}
          </h2>
          <ul className="mt-3 flex flex-wrap gap-2">
            {siblings.map((sibling) => (
              <li key={sibling.slug}>
                <Link
                  href={categoryPagePath(city.slug, sibling.slug)}
                  className="inline-block rounded-full border border-line bg-white px-4 py-2 text-sm text-navy hover:border-primary hover:text-primary"
                >
                  {sibling.name.ru} в {city.nameIn.ru}
                </Link>
              </li>
            ))}
          </ul>
        </section>

        <section aria-labelledby="other-cities" className="mt-8">
          <h2 id="other-cities" className="text-lg font-bold text-navy">
            {category.name.ru} в других городах
          </h2>
          <ul className="mt-3 flex flex-wrap gap-2">
            {otherCities.map((other) => (
              <li key={other.slug}>
                <Link
                  href={categoryPagePath(other.slug, category.slug)}
                  className="inline-block rounded-full border border-line bg-white px-4 py-2 text-sm text-navy hover:border-primary hover:text-primary"
                >
                  {category.name.ru} в {other.nameIn.ru}
                </Link>
              </li>
            ))}
          </ul>
        </section>

        <p className="mt-10 text-xs text-muted">
          Profi TJ: информационная площадка для поиска мастеров. Работы выполняет сам мастер.
          Страница: {siteUrl}
          {currentPath}
        </p>
      </div>
    </>
  );
}