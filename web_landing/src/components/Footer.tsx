import Link from "next/link";
import { CITIES, ROOT_CATEGORIES } from "@/lib/catalog";
import { getDictionary } from "@/lib/i18n";

export default function Footer() {
  const t = getDictionary();
  const year = new Date().getFullYear();
  return (
    <footer className="border-t border-line bg-slate-50">
      <div className="mx-auto grid max-w-6xl gap-8 px-4 py-10 sm:grid-cols-2 sm:px-6 lg:grid-cols-4">
        <div>
          <p className="text-lg font-bold text-navy">
            Profi <span className="text-primary">TJ</span>
          </p>
          <p className="mt-2 text-sm text-muted">
            {t.tagline}. Сервис запускается — сейчас на сайте примеры анкет.
          </p>
        </div>
        <nav aria-label="Категории услуг">
          <h2 className="text-sm font-semibold text-navy">{t.nav.categories}</h2>
          <ul className="mt-3 flex flex-col gap-2">
            {ROOT_CATEGORIES.map((category) => (
              <li key={category.slug}>
                <Link
                  href={`/dushanbe/${category.slug}`}
                  className="text-sm text-muted hover:text-primary"
                >
                  {category.name.ru}
                </Link>
              </li>
            ))}
          </ul>
        </nav>
        <nav aria-label="Города">
          <h2 className="text-sm font-semibold text-navy">{t.nav.cities}</h2>
          <ul className="mt-3 flex flex-col gap-2">
            {CITIES.map((city) => (
              <li key={city.slug}>
                <Link
                  href={`/${city.slug}/santekhniki-i-elektriki`}
                  className="text-sm text-muted hover:text-primary"
                >
                  Мастера в {city.nameIn.ru}
                </Link>
              </li>
            ))}
          </ul>
        </nav>
        <nav aria-label="Компания">
          <h2 className="text-sm font-semibold text-navy">Profi TJ</h2>
          <ul className="mt-3 flex flex-col gap-2">
            <li>
              <Link href="/master" className="text-sm text-muted hover:text-primary">
                {t.nav.forMasters}: 100 сомони бонус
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
      <div className="border-t border-line px-4 py-4 text-center text-xs text-muted">
        © {year} Profi TJ (рабочее название). Душанбе · Худжанд · Таджикистан. Цены в сомони (TJS).
      </div>
    </footer>
  );
}