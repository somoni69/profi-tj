"use client";

import { usePathname, useRouter } from "next/navigation";
import { useEffect, useId, useRef, useState } from "react";
import { CITIES, findCategory, findCity } from "@/lib/catalog";
import { setCity, useCity } from "@/lib/use-city";

/**
 * Выбор города в шапке. На странице города или услуги сразу открывает такую же
 * страницу нового города, на остальных меняет город всех ссылок и поиска.
 */
export default function CityPicker() {
  const router = useRouter();
  const [, pathCity = "", pathCategory = ""] = (usePathname() ?? "").split("/");
  const saved = useCity();
  const onCityPage = Boolean(
    findCity(pathCity) && (pathCategory === "" || findCategory(pathCategory)),
  );
  const city = onCityPage ? pathCity : saved;
  const cityIndex = CITIES.findIndex((item) => item.slug === city);

  const listId = useId();
  const buttonRef = useRef<HTMLButtonElement>(null);
  const listRef = useRef<HTMLUListElement>(null);
  const [open, setOpen] = useState(false);
  const [active, setActive] = useState(0);

  // Пришли по ссылке на страницу другого города — дальше ходим по нему же.
  useEffect(() => {
    if (onCityPage) setCity(pathCity);
  }, [onCityPage, pathCity]);

  // Фокус живёт на списке: стрелки и Escape работают сразу после открытия.
  useEffect(() => {
    if (open) listRef.current?.focus({ preventScroll: true });
  }, [open]);

  function show() {
    setActive(cityIndex);
    setOpen(true);
  }

  function close() {
    setOpen(false);
    buttonRef.current?.focus({ preventScroll: true });
  }

  function choose(index: number) {
    const { slug } = CITIES[index];
    close();
    setCity(slug);
    if (onCityPage && slug !== pathCity) {
      router.push(pathCategory ? `/${slug}/${pathCategory}` : `/${slug}`);
    }
  }

  function handleListKey(event: React.KeyboardEvent) {
    const last = CITIES.length - 1;
    const moves: Record<string, () => void> = {
      ArrowDown: () => setActive((index) => (index === last ? 0 : index + 1)),
      ArrowUp: () => setActive((index) => (index === 0 ? last : index - 1)),
      Home: () => setActive(0),
      End: () => setActive(last),
      Enter: () => choose(active),
      " ": () => choose(active),
      Escape: close,
    };
    const move = moves[event.key];
    if (!move) return;
    event.preventDefault();
    event.stopPropagation();
    move();
  }

  return (
    <div
      className="relative min-w-0"
      onBlur={(event) => {
        if (!event.currentTarget.contains(event.relatedTarget)) setOpen(false);
      }}
    >
      <button
        ref={buttonRef}
        type="button"
        aria-haspopup="listbox"
        aria-expanded={open}
        aria-controls={open ? listId : undefined}
        aria-label={`Город: ${CITIES[cityIndex].name.ru}`}
        // Иначе фокус уйдёт со списка раньше клика, и список закроется и откроется снова.
        onMouseDown={(event) => event.preventDefault()}
        onClick={() => (open ? close() : show())}
        onKeyDown={(event) => {
          if (event.key === "ArrowDown" || event.key === "ArrowUp") {
            event.preventDefault();
            show();
          }
        }}
        className={`flex h-11 max-w-full items-center gap-1.5 rounded-xl px-2.5 text-[0.95rem] font-semibold text-navy transition-colors hover:bg-navy/[0.06] ${open ? "bg-navy/[0.06]" : ""}`}
      >
        <svg
          aria-hidden="true"
          viewBox="0 0 20 20"
          fill="none"
          stroke="currentColor"
          strokeWidth="1.8"
          strokeLinejoin="round"
          className="h-[1.1rem] w-[1.1rem] shrink-0 text-primary"
        >
          <path d="M10 18s6-5.200 6-9.600a6 6 0 0 0-12 0C4 12.800 10 18 10 18Z" />
          <circle cx="10" cy="8.400" r="2.100" />
        </svg>
        <span className="truncate">{CITIES[cityIndex].name.ru}</span>
        <svg
          aria-hidden="true"
          viewBox="0 0 20 20"
          fill="none"
          stroke="currentColor"
          strokeWidth="2.4"
          strokeLinecap="round"
          strokeLinejoin="round"
          className={`h-3.5 w-3.5 shrink-0 transition-transform duration-200 motion-reduce:transition-none ${open ? "rotate-180" : ""}`}
        >
          <path d="M5 8l5 5 5-5" />
        </svg>
      </button>

      {open && (
        <ul
          ref={listRef}
          id={listId}
          role="listbox"
          tabIndex={-1}
          aria-label="Город"
          aria-activedescendant={`${listId}-${active}`}
          onKeyDown={handleListKey}
          className="list-in absolute right-0 top-[calc(100%+0.75rem)] w-56 rounded-2xl border-[3px] border-navy bg-white p-1.5 shadow-[0_18px_40px_-22px_rgb(23_25_29/0.55)] outline-none"
        >
          {CITIES.map((item, index) => (
            <li
              key={item.slug}
              id={`${listId}-${index}`}
              role="option"
              aria-selected={item.slug === city}
              onMouseEnter={() => setActive(index)}
              onMouseDown={(event) => event.preventDefault()}
              onClick={() => choose(index)}
              className={`flex cursor-pointer items-center justify-between rounded-lg px-3 py-2.5 leading-tight text-navy ${
                index === active ? "bg-surface" : ""
              } ${item.slug === city ? "font-bold" : "font-medium"}`}
            >
              {item.name.ru}
              {item.slug === city && (
                <svg
                  aria-hidden="true"
                  viewBox="0 0 20 20"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="2.6"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  className="h-[1.1rem] w-[1.1rem] text-primary"
                >
                  <path d="M4 10.500l4 4 8-9" />
                </svg>
              )}
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
