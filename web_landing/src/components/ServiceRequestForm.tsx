"use client";

import ClientRequestForm from "@/components/ClientRequestForm";
import { CITIES, ROOT_CATEGORIES, searchServices } from "@/lib/catalog";
import { setCity, useCity } from "@/lib/use-city";

const SERVICES = ROOT_CATEGORIES.map((root) => ({
  label: root.name.ru,
  options: root.children.map((child) => ({ slug: child.slug, name: child.name.ru })),
}));

const CITY_OPTIONS = CITIES.map((city) => ({ slug: city.slug, name: city.name.ru }));

const suggest = (text: string) => searchServices(text, 1)[0]?.category.slug;

/** Заявка там, где услуга ещё не известна: угадываем её по описанию, человек может поправить. */
export default function ServiceRequestForm({ citySlug }: { citySlug?: string }) {
  const city = useCity();
  return (
    <ClientRequestForm
      citySlug={citySlug ?? city}
      // Город из шапки легко не заметить: заявка уйдёт не туда. Поэтому он виден и здесь.
      cities={citySlug ? undefined : CITY_OPTIONS}
      onCityChange={setCity}
      services={SERVICES}
      suggest={suggest}
    />
  );
}
