import CategoryIcon from "@/components/CategoryIcon";
import CityLink from "@/components/CityLink";
import type { CatalogCategory } from "@/lib/catalog";

interface ServiceDirectoryProps {
  categories: CatalogCategory[];
  /** Город страницы; без него — выбранный в шапке. */
  citySlug?: string;
}

/** Весь каталог плитками: два больших направления сверху, три под ними. */
export default function ServiceDirectory({ categories, citySlug }: ServiceDirectoryProps) {
  return (
    <ul className="grid gap-3 sm:gap-4 md:grid-cols-2 lg:grid-cols-6">
      {categories.map((category, index) => (
        <li
          key={category.slug}
          className={`rise flex flex-col justify-between gap-7 rounded-3xl bg-surface p-5 sm:p-7 ${
            index < 2 ? "lg:col-span-3" : "lg:col-span-2"
          } ${index === 4 ? "md:max-lg:col-span-2" : ""}`}
        >
          <div className="flex items-start justify-between gap-4">
            <h3 className="text-balance text-2xl font-bold leading-[1.1] tracking-tight sm:text-[1.75rem]">
              <CityLink
                slug={category.slug}
                citySlug={citySlug}
                className="text-navy transition-colors hover:text-primary"
              >
                {category.name.ru}
              </CityLink>
            </h3>
            <CategoryIcon slug={category.slug} className="h-16 w-auto shrink-0 sm:h-20" />
          </div>
          <ul className="flex flex-wrap gap-2">
            {category.children.map((child) => (
              <li key={child.slug}>
                <CityLink
                  slug={child.slug}
                  citySlug={citySlug}
                  className="flex min-h-11 items-center rounded-xl bg-white px-4 py-2 text-[0.95rem] font-medium leading-tight text-navy transition-colors hover:bg-navy hover:text-white"
                >
                  {child.name.ru}
                </CityLink>
              </li>
            ))}
          </ul>
        </li>
      ))}
    </ul>
  );
}
