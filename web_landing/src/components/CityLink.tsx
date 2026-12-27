"use client";

import Link from "next/link";
import type { ComponentProps } from "react";
import { useCity } from "@/lib/use-city";

interface CityLinkProps extends Omit<ComponentProps<typeof Link>, "href"> {
  /** Slug услуги или направления. */
  slug: string;
  /** Город страницы; без него — выбранный в шапке. */
  citySlug?: string;
}

/** Ссылка на услугу в городе посетителя. */
export default function CityLink({ slug, citySlug, ...props }: CityLinkProps) {
  const city = useCity();
  return <Link href={`/${citySlug ?? city}/${slug}`} {...props} />;
}
