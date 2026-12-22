import Link from "next/link";
import { leadPriceFrom, type CatalogCategory } from "@/lib/catalog";

interface ServiceDirectoryProps {
  categories: CatalogCategory[];
  citySlug?: string;
}

/** Каталог строками: направление слева, все его услуги — прямыми ссылками справа. */
export default function ServiceDirectory({
  categories,
  citySlug = "dushanbe",
}: ServiceDirectoryProps) {
  return (
    <ul className="mt-10 border-t border-navy">
      {categories.map((category) => (
        <li
          key={category.slug}
          className="grid gap-4 border-b border-line py-7 lg:grid-cols-[minmax(0,5fr)_minmax(0,7fr)] lg:gap-10"
        >
          <div>
            <h3 className="text-xl font-semibold tracking-tight sm:text-2xl">
              <Link
                href={`/${citySlug}/${category.slug}`}
                className="text-navy transition-colors hover:text-primary"
              >
                {category.name.ru}
              </Link>
            </h3>
            <p className="mt-1.5 text-sm tabular-nums text-muted">
              Отклик мастера от {leadPriceFrom(category)} сомони
            </p>
          </div>
          <ul className="flex flex-wrap content-start gap-2">
            {category.children.map((child) => (
              <li key={child.slug}>
                <Link
                  href={`/${citySlug}/${child.slug}`}
                  className="inline-block rounded-lg border border-line px-3.5 py-2 text-sm text-navy transition-colors hover:border-primary hover:bg-primary-light hover:text-primary"
                >
                  {child.name.ru}
                </Link>
              </li>
            ))}
          </ul>
        </li>
      ))}
    </ul>
  );
}
