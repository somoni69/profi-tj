import CityLink from "@/components/CityLink";
import { findCategory } from "@/lib/catalog";

const QUICK = ["santekhniki", "elektriki", "konditsionery", "uborka-kvartir"]
  .map(findCategory)
  .filter((category) => category !== undefined);

/** Услуги в одно касание под поиском. */
export default function QuickLinks({ citySlug }: { citySlug?: string }) {
  return (
    <ul
      aria-label="Быстрый выбор услуги"
      className="flex gap-2 max-sm:-mx-4 max-sm:overflow-x-auto max-sm:px-4 max-sm:[scrollbar-width:none] sm:flex-wrap"
    >
      {QUICK.map((category) => (
        <li key={category.slug} className="shrink-0">
          <CityLink
            slug={category.slug}
            citySlug={citySlug}
            className="flex min-h-11 items-center rounded-xl bg-white/70 px-4 text-[0.95rem] font-semibold text-navy transition-colors hover:bg-navy hover:text-white"
          >
            {category.name.ru}
          </CityLink>
        </li>
      ))}
    </ul>
  );
}
