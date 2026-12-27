import CityLink from "@/components/CityLink";
import type { CatalogCategory } from "@/lib/catalog";

interface ServiceDirectoryProps {
  categories: CatalogCategory[];
}

/** Весь каталог сразу, колонками, как оглавление: без рамок и лишних подписей. */
export default function ServiceDirectory({ categories }: ServiceDirectoryProps) {
  return (
    <ul className="grid gap-x-8 gap-y-10 sm:grid-cols-2 lg:grid-cols-5">
      {categories.map((category) => (
        <li key={category.slug} className="flex flex-col border-t-[3px] border-navy pt-4">
          <h3 className="text-xl font-bold leading-tight tracking-tight lg:min-h-[4.75rem]">
            <CityLink
              slug={category.slug}
              className="text-navy transition-colors hover:text-primary"
            >
              {category.name.ru}
            </CityLink>
          </h3>
          <ul className="mt-3 flex flex-col">
            {category.children.map((child) => (
              <li key={child.slug}>
                <CityLink
                  slug={child.slug}
                  className="block py-1.5 leading-snug text-muted transition-colors hover:text-primary"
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
