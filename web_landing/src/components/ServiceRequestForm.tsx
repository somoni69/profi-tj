"use client";

import ClientRequestForm from "@/components/ClientRequestForm";
import { ROOT_CATEGORIES, searchServices } from "@/lib/catalog";
import { useCity } from "@/lib/use-city";

const SERVICES = ROOT_CATEGORIES.map((root) => ({
  label: root.name.ru,
  options: root.children.map((child) => ({ slug: child.slug, name: child.name.ru })),
}));

const suggest = (text: string) => searchServices(text, 1)[0]?.category.slug;

/** Заявка там, где услуга ещё не известна: угадываем её по описанию, человек может поправить. */
export default function ServiceRequestForm({ citySlug }: { citySlug?: string }) {
  const city = useCity();
  return <ClientRequestForm citySlug={citySlug ?? city} services={SERVICES} suggest={suggest} />;
}
