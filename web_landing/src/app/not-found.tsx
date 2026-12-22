import { ButtonLink } from "@/components/ui/Button";
import { ROOT_CATEGORIES } from "@/lib/catalog";
import Link from "next/link";

export default function NotFound() {
  return (
    <div className="mx-auto max-w-3xl px-4 py-24 sm:px-6">
      <p className="text-7xl font-semibold tracking-tight text-primary">404</p>
      <h1 className="mt-4 text-4xl font-semibold tracking-tight text-navy">Такой страницы нет</h1>
      <p className="mt-2 text-muted">
        Возможно, услуга или город указаны неверно. Начните с главной или выберите категорию:
      </p>
      <ul className="mt-6 flex flex-wrap gap-2">
        {ROOT_CATEGORIES.map((category) => (
          <li key={category.slug}>
            <Link
              href={`/dushanbe/${category.slug}`}
              className="inline-block rounded-lg border border-line px-3.5 py-2 text-sm text-navy hover:border-primary hover:text-primary"
            >
              {category.name.ru}
            </Link>
          </li>
        ))}
      </ul>
      <div className="mt-8">
        <ButtonLink href="/">На главную</ButtonLink>
      </div>
    </div>
  );
}