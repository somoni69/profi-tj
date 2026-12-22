import Image from "next/image";
import Link from "next/link";
import Badge from "@/components/ui/Badge";
import { findCategory } from "@/lib/catalog";
import { experienceLabel, ordersLabel, priceUnitLabel, ratingLabel, reviewsLabel } from "@/lib/labels";
import { isAllowedMediaUrl, isUuid } from "@/lib/config";
import { specialistPagePath } from "@/lib/seo";
import type { SpecialistCard as SpecialistCardData } from "@/lib/types";

function initials(name: string): string {
  return name
    .split(/\s+/)
    .slice(0, 2)
    .map((part) => part[0]?.toUpperCase() ?? "")
    .join("");
}

interface SpecialistCardProps {
  specialist: SpecialistCardData;
  /** Показывать пометку «Пример анкеты» (demo-режим). */
  isDemo?: boolean;
}

export default function SpecialistCard({ specialist, isDemo = false }: SpecialistCardProps) {
  // Изображение — только с наших доменов: иначе next/image бросает исключение
  // на SSR, а сырой <img> тянет запрос к чужому хосту (аудит W-M3/W-M5).
  const avatar = isAllowedMediaUrl(specialist.avatar_url) ? specialist.avatar_url : null;
  // Идентификатор из БД попадает в href — проверяем формат (аудит W-M5).
  const linkable = isUuid(specialist.id);
  const rating = ratingLabel(specialist.rating_avg, specialist.reviews_count);

  return (
    <article className="flex flex-col gap-3 rounded-xl border border-line bg-white p-5 shadow-sm">
      <div className="flex items-start gap-3">
        {avatar ? (
          <Image
            src={avatar}
            alt={`Фото мастера ${specialist.name}`}
            className="h-12 w-12 rounded-full object-cover"
            width={48}
            height={48}
            loading="lazy"
            decoding="async"
          />
        ) : (
          <span
            aria-hidden="true"
            className="flex h-12 w-12 shrink-0 items-center justify-center rounded-full bg-primary-light text-sm font-bold text-primary"
          >
            {initials(specialist.name)}
          </span>
        )}
        <div className="min-w-0">
          <h3 className="truncate text-base font-semibold text-navy">
            {linkable ? (
              <Link href={specialistPagePath(specialist.id)} className="hover:text-primary">
                {specialist.name}
              </Link>
            ) : (
              specialist.name
            )}
          </h3>
          <p className="text-sm text-muted">
            {specialist.city?.name_ru ?? "Город не указан"} · {experienceLabel(specialist.experience_years)}
          </p>
        </div>
      </div>

      <div className="flex flex-wrap items-center gap-2">
        {specialist.is_verified_passport ? (
          <Badge variant="verified" />
        ) : (
          <Badge variant="pending" />
        )}
        {isDemo && <Badge variant="demo" />}
      </div>

      <p className="flex items-center gap-1.5 text-sm">
        <svg aria-hidden="true" viewBox="0 0 20 20" fill="currentColor" className="h-4 w-4 text-accent">
          <path
            fillRule="evenodd"
            d="M10.868 2.884c-.321-.772-1.415-.772-1.736 0l-1.83 4.401-4.753.381c-.833.067-1.171 1.107-.536 1.651l3.62 3.102-1.106 4.637c-.194.813.691 1.456 1.405 1.02L10 15.591l4.069 2.485c.713.436 1.598-.207 1.404-1.02l-1.106-4.637 3.62-3.102c.635-.544.297-1.584-.536-1.65l-4.752-.382-1.831-4.401z"
            clipRule="evenodd"
          />
        </svg>
        {rating && <span className="font-semibold tabular-nums text-navy">{rating}</span>}
        <span className="text-muted">
          {rating ? reviewsLabel(specialist.reviews_count) : "Пока нет отзывов"}
          {specialist.completed_orders_count > 0 &&
            ` · ${ordersLabel(specialist.completed_orders_count)}`}
        </span>
      </p>

      {specialist.bio ? (
        <p className="line-clamp-3 text-sm text-muted">{specialist.bio}</p>
      ) : null}

      {specialist.services.length > 0 && (
        <ul className="mt-auto flex flex-col gap-1 border-t border-line pt-3 text-sm">
          {specialist.services.slice(0, 3).map((service) => {
            const category = service.category_slug ? findCategory(service.category_slug) : undefined;
            return (
              <li key={service.category_id} className="flex items-baseline justify-between gap-2">
                <span className="text-navy">{category?.name.ru ?? "Услуга"}</span>
                <span className="whitespace-nowrap font-medium tabular-nums text-navy">
                  от {Number(service.price_from_tjs)} сомони{" "}
                  <span className="font-normal text-muted">
                    {priceUnitLabel(service.price_unit)}
                  </span>
                </span>
              </li>
            );
          })}
        </ul>
      )}
    </article>
  );
}
