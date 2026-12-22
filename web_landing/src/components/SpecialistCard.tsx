import Image from "next/image";
import Link from "next/link";
import StarIcon from "@/components/StarIcon";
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
    <article className="flex flex-col gap-4 rounded-2xl border border-line bg-white p-5 transition-colors hover:border-navy/30">
      <div className="flex items-start gap-3">
        {avatar ? (
          <Image
            src={avatar}
            alt={`Фото мастера ${specialist.name}`}
            className="h-14 w-14 rounded-2xl object-cover"
            width={56}
            height={56}
            loading="lazy"
            decoding="async"
          />
        ) : (
          <span
            aria-hidden="true"
            className="flex h-14 w-14 shrink-0 items-center justify-center rounded-2xl bg-surface text-base font-semibold text-navy"
          >
            {initials(specialist.name)}
          </span>
        )}
        <div className="min-w-0">
          <h3 className="truncate text-lg font-semibold tracking-tight text-navy">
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
        <StarIcon />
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
                <span className="whitespace-nowrap font-medium text-navy">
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
