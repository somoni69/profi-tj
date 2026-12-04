import Link from "next/link";
import { leadPriceFrom, type CatalogCategory } from "@/lib/catalog";

const ICONS: Record<string, React.ReactNode> = {
  "santehnika-i-elektrika": (
    <path d="M11.42 15.17L17.25 21A2.652 2.652 0 0021 17.25l-5.877-5.877M11.42 15.17l2.496-3.03c.317-.384.74-.626 1.208-.766M11.42 15.17l-4.655 5.653a2.548 2.548 0 11-3.586-3.586l6.837-5.63m5.108-.233c.55-.164 1.163-.188 1.743-.14a4.5 4.5 0 004.486-6.336l-3.276 3.277a3.004 3.004 0 01-2.25-2.25l3.276-3.276a4.5 4.5 0 00-6.336 4.486c.091 1.076-.071 2.264-.904 2.95l-.102.085" />
  ),
  "remont-bytovoy-tehniki": (
    <path d="M8.25 3v1.5M4.5 8.25H3m18 0h-1.5M4.5 12H3m18 0h-1.5m-15 3.75H3m18 0h-1.5M8.25 19.5V21M12 3v1.5m0 15V21m3.75-18v1.5m0 15V21m-9-1.5h10.5a2.25 2.25 0 002.25-2.25V6.75a2.25 2.25 0 00-2.25-2.25H6.75A2.25 2.25 0 004.5 6.75v10.5a2.25 2.25 0 002.25 2.25zm.75-12h9v9h-9v-9z" />
  ),
  klining: (
    <path d="M9.813 15.904L9 18.75l-.813-2.846a4.5 4.5 0 00-3.09-3.09L2.25 12l2.846-.813a4.5 4.5 0 003.09-3.09L9 5.25l.813 2.846a4.5 4.5 0 003.09 3.09L15.75 12l-2.846.813a4.5 4.5 0 00-3.09 3.09zM18.259 8.715L18 9.75l-.259-1.035a3.375 3.375 0 00-2.455-2.456L14.25 6l1.036-.259a3.375 3.375 0 002.455-2.456L18 2.25l.259 1.035a3.375 3.375 0 002.456 2.456L21.75 6l-1.035.259a3.375 3.375 0 00-2.456 2.456z" />
  ),
  "usto-na-chas": (
    <path d="M21.75 6.75a4.5 4.5 0 01-4.884 4.484c-1.076-.091-2.264.071-2.95.904l-7.152 8.684a2.548 2.548 0 11-3.586-3.586l8.684-7.152c.833-.686.995-1.874.904-2.95a4.5 4.5 0 016.336-4.486l-3.276 3.276a3.004 3.004 0 002.25 2.25l3.276-3.276c.256.565.398 1.192.398 1.852z" />
  ),
  "repetitory-i-avtoinstruktory": (
    <path d="M12 6.042A8.967 8.967 0 006 3.75c-1.052 0-2.062.18-3 .512v14.25A8.987 8.987 0 016 18c2.305 0 4.408.867 6 2.292m0-14.25a8.966 8.966 0 016-2.292c1.052 0 2.062.18 3 .512v14.25A8.987 8.987 0 0018 18a8.967 8.967 0 00-6 2.292m0-14.25v14.25" />
  ),
};

interface CategoryCardProps {
  category: CatalogCategory;
  citySlug?: string;
}

export default function CategoryCard({ category, citySlug = "dushanbe" }: CategoryCardProps) {
  const icon = ICONS[category.slug] ?? ICONS["usto-na-chas"];
  return (
    <Link
      href={`/${citySlug}/${category.slug}`}
      className="group flex flex-col gap-3 rounded-xl border border-line bg-white p-5 shadow-sm transition-all duration-200 hover:-translate-y-1 hover:border-primary/40 hover:shadow-md focus-visible:-translate-y-1 focus-visible:shadow-md"
    >
      <span className="inline-flex h-11 w-11 items-center justify-center rounded-lg bg-primary-light text-primary transition-colors duration-200 group-hover:bg-primary group-hover:text-white">
        <svg
          aria-hidden="true"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="1.5"
          strokeLinecap="round"
          strokeLinejoin="round"
          className="h-6 w-6"
        >
          {icon}
        </svg>
      </span>
      <span className="text-base font-semibold text-navy group-hover:text-primary">
        {category.name.ru}
      </span>
      {category.children.length > 0 && (
        <span className="text-sm text-muted">
          {category.children
            .slice(0, 3)
            .map((child) => child.name.ru)
            .join(" · ")}
          {category.children.length > 3 ? " …" : ""}
        </span>
      )}
      <span className="mt-auto text-xs tabular-nums text-muted">
        Отклик мастера от {leadPriceFrom(category)} сомони
      </span>
    </Link>
  );
}