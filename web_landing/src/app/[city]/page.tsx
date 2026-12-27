import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import Breadcrumbs from "@/components/Breadcrumbs";
import Faq from "@/components/Faq";
import QuickLinks from "@/components/QuickLinks";
import RequestSection from "@/components/RequestSection";
import SearchBar from "@/components/SearchBar";
import ServiceDirectory from "@/components/ServiceDirectory";
import ServiceRequestForm from "@/components/ServiceRequestForm";
import { LivingRoom } from "@/components/house/rooms";
import { CITIES, ROOT_CATEGORIES, findCity } from "@/lib/catalog";
import { getSiteUrl } from "@/lib/config";
import { buildCityJsonLd, buildCityMetadata, cityPagePath, serializeJsonLd } from "@/lib/seo";
import { cityFaq } from "@/lib/service-content";

interface PageParams {
  city: string;
}

/** Страница города: все услуги города в одном месте. */
export function generateStaticParams(): PageParams[] {
  return CITIES.map((city) => ({ city: city.slug }));
}

export const dynamicParams = false;

export async function generateMetadata({
  params,
}: {
  params: Promise<PageParams>;
}): Promise<Metadata> {
  const city = findCity((await params).city);
  return city ? buildCityMetadata(city, getSiteUrl()) : {};
}

const HEADING = "text-balance text-4xl font-bold leading-[1.02] tracking-[-0.035em] text-navy sm:text-6xl";

export default async function CityPage({ params }: { params: Promise<PageParams> }) {
  const city = findCity((await params).city);
  if (!city) notFound();

  const faq = cityFaq(city);

  return (
    <>
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{
          __html: serializeJsonLd(buildCityJsonLd({ city, faq, siteUrl: getSiteUrl() })),
        }}
      />

      <section className="-mt-20 bg-sky pt-20">
        <div className="mx-auto max-w-7xl px-4 pb-14 pt-4 sm:px-6 sm:pb-20">
          <Breadcrumbs items={[{ label: "Главная", href: "/" }, { label: city.name.ru }]} />
          <div className="mt-8 grid items-center gap-10 lg:grid-cols-[minmax(0,7fr)_minmax(0,5fr)]">
            <div className="min-w-0">
              <h1 className="text-balance text-[min(2.75rem,12vw)] font-extrabold leading-[0.95] tracking-[-0.045em] text-navy sm:text-7xl">
                Мастера в&nbsp;{city.nameIn.ru}
              </h1>
              <p className="mt-5 max-w-xl text-pretty text-lg leading-snug text-navy">
                Ремонт, уборка, сборка мебели, репетиторы. Опишите задачу: подберём мастера и
                позвоним.
              </p>
              <div className="mt-7 flex flex-col gap-3">
                <SearchBar />
                <QuickLinks citySlug={city.slug} />
              </div>
              {city.districts.length > 0 && (
                <p className="mt-5 text-sm text-muted">
                  Районы: {city.districts.map((district) => district.name.ru).join(", ")}
                </p>
              )}
            </div>
            <div className="border-8 border-navy max-lg:hidden">
              <LivingRoom citySlug={city.slug} />
            </div>
          </div>
        </div>
      </section>

      <section id="categories" className="scroll-mt-6">
        <div className="mx-auto max-w-7xl px-4 py-16 sm:px-6 sm:py-24">
          <h2 className={HEADING}>Услуги в {city.nameIn.ru}</h2>
          <div className="mt-10 sm:mt-14">
            <ServiceDirectory categories={ROOT_CATEGORIES} citySlug={city.slug} />
          </div>
        </div>
      </section>

      <RequestSection
        title="Расскажите, что случилось"
        text={<p>{city.name.ru}. Без регистрации и бесплатно.</p>}
      >
        <ServiceRequestForm citySlug={city.slug} />
      </RequestSection>

      <section className="mx-auto grid max-w-7xl gap-x-12 gap-y-8 px-4 pt-16 sm:px-6 sm:pt-24 lg:grid-cols-[minmax(0,5fr)_minmax(0,7fr)]">
        <h2 className={HEADING}>Частые вопросы</h2>
        <Faq items={faq} />
      </section>

      <nav
        aria-labelledby="other-cities"
        className="mx-auto max-w-7xl px-4 pb-10 pt-16 sm:px-6"
      >
        <h2 id="other-cities" className="text-xl font-bold tracking-tight text-navy">
          Другие города
        </h2>
        <ul className="mt-4 flex flex-wrap gap-2">
          {CITIES.filter((other) => other.slug !== city.slug).map((other) => (
            <li key={other.slug}>
              <Link
                href={cityPagePath(other.slug)}
                className="flex min-h-11 items-center rounded-xl bg-surface px-4 font-medium text-navy transition-colors hover:bg-navy hover:text-white"
              >
                {other.name.ru}
              </Link>
            </li>
          ))}
        </ul>
      </nav>
    </>
  );
}
