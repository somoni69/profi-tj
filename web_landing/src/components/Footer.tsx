import Link from "next/link";
import CityLink from "@/components/CityLink";
import CurrentYear from "@/components/CurrentYear";
import Logo from "@/components/Logo";
import { ROOT_CATEGORIES } from "@/lib/catalog";
import { getApiBaseUrl } from "@/lib/config";
import { getDictionary } from "@/lib/i18n";

export default function Footer() {
  const t = getDictionary();
  return (
    <footer className="border-t border-line bg-surface">
      <div className="mx-auto grid max-w-7xl gap-8 px-4 py-14 sm:grid-cols-2 sm:px-6 lg:grid-cols-[2fr_1.5fr_1fr]">
        <div className="sm:col-span-2 lg:col-span-1">
          <Logo className="h-8 w-auto" />
          <p className="mt-2 text-sm text-muted">
            {t.tagline}.{getApiBaseUrl() ? null : " Сервис запускается. Сейчас на сайте примеры анкет."}
          </p>
        </div>
        <nav aria-label="Категории услуг">
          <h2 className="text-sm font-semibold text-navy">{t.nav.categories}</h2>
          <ul className="mt-3 flex flex-col gap-2">
            {ROOT_CATEGORIES.map((category) => (
              <li key={category.slug}>
                <CityLink
                  slug={category.slug}
                  className="text-sm text-muted hover:text-primary"
                >
                  {category.name.ru}
                </CityLink>
              </li>
            ))}
          </ul>
        </nav>
        <nav aria-label="Компания">
          <h2 className="text-sm font-semibold text-navy">Profi TJ</h2>
          <ul className="mt-3 flex flex-col gap-2">
            <li>
              <Link href="/master" className="text-sm text-muted hover:text-primary">
                {t.nav.forMasters}
              </Link>
            </li>
            <li>
              <Link href="/privacy" className="text-sm text-muted hover:text-primary">
                {t.nav.privacy}
              </Link>
            </li>
          </ul>
        </nav>
      </div>
      <div className="border-t border-line mx-auto max-w-7xl px-4 py-5 text-sm text-muted sm:px-6">
        © <CurrentYear /> Profi TJ. Душанбе · Таджикистан
      </div>
    </footer>
  );
}