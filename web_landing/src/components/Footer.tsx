import Link from "next/link";
import CityLink from "@/components/CityLink";
import CurrentYear from "@/components/CurrentYear";
import Logo from "@/components/Logo";
import { CITIES, ROOT_CATEGORIES } from "@/lib/catalog";
import { getApiBaseUrl } from "@/lib/config";
import { getDictionary } from "@/lib/i18n";

/** Верхний край подвала — горы ночью: те же, что стоят за домом днём. */
function NightMountains() {
  return (
    <svg
      viewBox="0 0 1600 150"
      preserveAspectRatio="xMidYMax slice"
      aria-hidden="true"
      className="relative -mb-0.5 block h-24 w-full sm:h-36"
    >
      <path
        d="M0 110L130 60L210 92L360 14L470 84L560 52L720 112L860 34L960 88L1090 6L1230 88L1330 50L1460 104L1600 58V151H0Z"
        className="fill-navy"
      />
      <path
        d="M360 14L312 39L338 46L356 34L378 52L399 39ZM860 34L818 57L844 64L862 52L880 66L903 57ZM1090 6L1037 38L1066 48L1088 32L1112 52L1140 36Z"
        fill="#fff"
        strokeWidth="5"
        strokeLinejoin="round"
        className="stroke-navy"
      />
    </svg>
  );
}

export default function Footer() {
  const t = getDictionary();
  return (
    <footer>
      <NightMountains />
      <div className="bg-navy text-white">
        <div className="mx-auto max-w-7xl px-4 pb-7 pt-6 sm:px-6 sm:pt-8">
          <nav aria-label="Категории услуг">
            <ul className="grid gap-x-10 gap-y-3 sm:grid-cols-2 lg:grid-cols-3">
              {ROOT_CATEGORIES.map((category) => (
                <li key={category.slug}>
                  <CityLink
                    slug={category.slug}
                    className="group flex items-start justify-between gap-4 border-b border-white/15 pb-3 text-xl font-bold leading-tight tracking-tight transition-colors hover:border-white sm:text-2xl"
                  >
                    {category.name.ru}
                    <svg
                      aria-hidden="true"
                      viewBox="0 0 20 20"
                      fill="none"
                      stroke="currentColor"
                      strokeWidth="2.2"
                      strokeLinecap="round"
                      strokeLinejoin="round"
                      className="mt-1 h-5 w-5 shrink-0 text-white/40 transition-[transform,color] duration-200 group-hover:translate-x-1 group-hover:text-white motion-reduce:transition-none"
                    >
                      <path d="M4 10h12M11 5l5 5-5 5" />
                    </svg>
                  </CityLink>
                </li>
              ))}
            </ul>
          </nav>

          <nav aria-label="Города" className="mt-8">
            <ul className="flex flex-wrap gap-x-6 text-white/70">
              {CITIES.map((city) => (
                <li key={city.slug}>
                  <Link
                    href={`/${city.slug}`}
                    className="flex min-h-11 items-center transition-colors hover:text-white"
                  >
                    Мастера в {city.nameIn.ru}
                  </Link>
                </li>
              ))}
            </ul>
          </nav>

          <div className="mt-6 flex flex-wrap items-center gap-x-8 gap-y-4 text-sm text-white/70">
            <Logo variant="dark" className="h-10 w-auto" />
            <p>
              © <CurrentYear /> Profi TJ. Душанбе · Таджикистан
            </p>
            <nav aria-label="Компания" className="flex flex-wrap gap-x-6 gap-y-2 sm:ml-auto">
              <Link href="/master" className="transition-colors hover:text-white">
                {t.nav.forMasters}
              </Link>
              <Link href="/privacy" className="transition-colors hover:text-white">
                {t.nav.privacy}
              </Link>
            </nav>
          </div>
          {!getApiBaseUrl() && (
            <p className="mt-4 text-sm text-white/70">
              Сервис запускается. Сейчас на сайте примеры анкет.
            </p>
          )}
        </div>
      </div>
    </footer>
  );
}
