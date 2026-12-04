import Image from "next/image";
import Link from "next/link";
import Badge from "@/components/ui/Badge";
import { findCategory } from "@/lib/catalog";
import { isAllowedMediaUrl, isUuid } from "@/lib/config";
import { specialistPagePath } from "@/lib/seo";
import type { SpecialistCard as SpecialistCardData } from "@/lib/types";

const UNIT_LABELS: Record<string, string> = {
  project: "за работу",
  hour: "в час",
  m2: "за м²",
  item: "за шт.",
};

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
            {specialist.city?.name_ru ?? "Город не указан"} · {specialist.experience_years} лет опыта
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
        <span className="font-semibold tabular-nums text-navy">
          {Number.isFinite(Number(specialist.rating_avg)) ? Number(specialist.rating_avg).toFixed(1) : "—"}
        </span>
        <span className="text-muted">
          {specialist.reviews_count} отзывов · {specialist.completed_orders_count} заказов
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
                    {UNIT_LABELS[service.price_unit] ?? ""}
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
