import { ButtonLink } from "@/components/ui/Button";
import { RepairRoom } from "@/components/house/rooms";
import { ROOT_CATEGORIES } from "@/lib/catalog";
import CityLink from "@/components/CityLink";

export default function NotFound() {
  return (
    <div className="mx-auto max-w-3xl px-4 py-14 sm:px-6">
      <div className="max-w-md border-8 border-navy">
        <RepairRoom />
      </div>
      <h1 className="mt-8 text-4xl font-bold tracking-[-0.035em] text-navy">404: страница упала вместе с полкой</h1>
      <p className="mt-2 text-muted">
        Возможно, услуга или город указаны неверно. Начните с главной или выберите категорию:
      </p>
      <ul className="mt-6 flex flex-wrap gap-2">
        {ROOT_CATEGORIES.map((category) => (
          <li key={category.slug}>
            <CityLink
              slug={category.slug}
              className="inline-block rounded-lg border border-line px-3.5 py-2 text-sm text-navy hover:border-primary hover:text-primary"
            >
              {category.name.ru}
            </CityLink>
          </li>
        ))}
      </ul>
      <div className="mt-8">
        <ButtonLink href="/">На главную</ButtonLink>
      </div>
    </div>
  );
}