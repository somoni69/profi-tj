"use client";

import { usePathname, useRouter } from "next/navigation";
import { useEffect } from "react";
import { CITIES, findCategory, findCity } from "@/lib/catalog";
import { setCity, useCity } from "@/lib/use-city";

/**
 * Выбор города в шапке. На странице услуги сразу открывает ту же услугу в
 * новом городе, на остальных меняет город всех ссылок и поиска.
 */
export default function CityPicker() {
  const router = useRouter();
  const [, pathCity = "", pathCategory = ""] = (usePathname() ?? "").split("/");
  const saved = useCity();
  const onServicePage = Boolean(findCity(pathCity) && findCategory(pathCategory));
  const city = onServicePage ? pathCity : saved;

  // Пришли по ссылке на услугу другого города — дальше ходим по нему же.
  useEffect(() => {
    if (onServicePage) setCity(pathCity);
  }, [onServicePage, pathCity]);

  return (
    <label className="relative flex min-w-0 items-center rounded-xl text-navy transition-colors hover:bg-navy/[0.06]">
      <span className="sr-only">Город</span>
      <svg
        aria-hidden="true"
        viewBox="0 0 20 20"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.8"
        className="pointer-events-none absolute left-2.5 h-[1.1rem] w-[1.1rem] text-primary"
      >
        <path d="M10 18s6-5.2 6-9.600a6 6 0 0 0-12 0C4 12.800 10 18 10 18Z" strokeLinejoin="round" />
        <circle cx="10" cy="8.400" r="2.100" />
      </svg>
      <select
        value={city}
        onChange={(event) => {
          setCity(event.target.value);
          if (onServicePage) router.push(`/${event.target.value}/${pathCategory}`);
        }}
        className="h-11 min-w-0 cursor-pointer appearance-none text-ellipsis rounded-xl bg-transparent pl-9 pr-7 text-[0.95rem] font-semibold [field-sizing:content]"
      >
        {CITIES.map((item) => (
          <option key={item.slug} value={item.slug} className="bg-white text-navy">
            {item.name.ru}
          </option>
        ))}
      </select>
      <svg
        aria-hidden="true"
        viewBox="0 0 20 20"
        fill="none"
        stroke="currentColor"
        strokeWidth="2.2"
        strokeLinecap="round"
        strokeLinejoin="round"
        className="pointer-events-none absolute right-2 h-3.5 w-3.5"
      >
        <path d="M5 8l5 5 5-5" />
      </svg>
    </label>
  );
}
