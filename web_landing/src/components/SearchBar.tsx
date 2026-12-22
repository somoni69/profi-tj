"use client";

import { useId, useMemo, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import Button from "@/components/ui/Button";
import { CITIES, searchServices } from "@/lib/catalog";
import { getDictionary } from "@/lib/i18n";

interface SearchBarProps {
  defaultCitySlug?: string;
}

/** Поисковая строка с автокомплитом услуг (фильтрует подкатегории каталога). */
export default function SearchBar({ defaultCitySlug = "dushanbe" }: SearchBarProps) {
  const t = getDictionary();
  const router = useRouter();
  const listboxId = useId();
  const inputId = useId();
  const cityId = useId();
  const rootRef = useRef<HTMLDivElement>(null);

  const [query, setQuery] = useState("");
  const [citySlug, setCitySlug] = useState(defaultCitySlug);
  const [open, setOpen] = useState(false);
  const [activeIndex, setActiveIndex] = useState(-1);
  const [hint, setHint] = useState<string | null>(null);

  const suggestions = useMemo(() => searchServices(query), [query]);
  const showList = open && suggestions.length > 0;

  function goTo(categorySlug: string) {
    setOpen(false);
    setHint(null);
    router.push(`/${citySlug}/${categorySlug}`);
  }

  function handleSubmit(event: React.FormEvent) {
    event.preventDefault();
    const chosen = suggestions[activeIndex] ?? suggestions[0];
    if (chosen) {
      goTo(chosen.category.slug);
    } else {
      setHint("Не нашли такую услугу. Выберите вариант из списка или посмотрите категории ниже.");
    }
  }

  function handleKeyDown(event: React.KeyboardEvent<HTMLInputElement>) {
    if (!showList) return;
    if (event.key === "ArrowDown") {
      event.preventDefault();
      setActiveIndex((index) => (index + 1) % suggestions.length);
    } else if (event.key === "ArrowUp") {
      event.preventDefault();
      setActiveIndex((index) => (index <= 0 ? suggestions.length - 1 : index - 1));
    } else if (event.key === "Escape") {
      setOpen(false);
      setActiveIndex(-1);
    }
  }

  return (
    <div ref={rootRef} className="w-full">
      <form
        onSubmit={handleSubmit}
        role="search"
        aria-label="Поиск услуг Profi TJ"
        className="flex flex-col gap-1.5 rounded-2xl border border-navy/15 bg-white p-1.5 shadow-[0_12px_32px_-16px_rgb(23_25_29/0.25)] sm:flex-row sm:items-center"
        onBlur={(event) => {
          if (!event.currentTarget.contains(event.relatedTarget as Node | null)) {
            setOpen(false);
          }
        }}
      >
        <div className="border-b border-line sm:w-40 sm:border-b-0 sm:border-r">
          <label htmlFor={cityId} className="sr-only">
            Город
          </label>
          <select
            id={cityId}
            value={citySlug}
            onChange={(event) => setCitySlug(event.target.value)}
            className="w-full cursor-pointer rounded-xl bg-white px-3 py-3 text-base font-medium text-navy"
          >
            {CITIES.map((city) => (
              <option key={city.slug} value={city.slug}>
                {city.name.ru}
              </option>
            ))}
          </select>
        </div>

        <div className="relative flex-1">
          <label htmlFor={inputId} className="sr-only">
            {t.common.search}
          </label>
          <input
            id={inputId}
            type="text"
            role="combobox"
            aria-expanded={showList}
            aria-controls={listboxId}
            aria-autocomplete="list"
            aria-activedescendant={
              showList && activeIndex >= 0 ? `${listboxId}-opt-${activeIndex}` : undefined
            }
            autoComplete="off"
            placeholder={t.common.searchPlaceholder}
            value={query}
            onChange={(event) => {
              setQuery(event.target.value);
              setOpen(true);
              setActiveIndex(-1);
              setHint(null);
            }}
            onFocus={() => setOpen(true)}
            onKeyDown={handleKeyDown}
            className="w-full rounded-xl bg-white px-3 py-3 text-base text-navy placeholder:text-muted"
          />
          {showList && (
            <ul
              id={listboxId}
              role="listbox"
              aria-label="Подходящие услуги"
              className="absolute left-0 right-0 top-full z-30 mt-3 max-h-72 overflow-auto rounded-xl border border-line bg-white py-1 shadow-lg"
            >
              {suggestions.map((suggestion, index) => (
                <li
                  key={suggestion.category.slug}
                  id={`${listboxId}-opt-${index}`}
                  role="option"
                  aria-selected={index === activeIndex}
                  className={`cursor-pointer px-3.5 py-2.5 text-sm ${
                    index === activeIndex ? "bg-primary-light text-primary" : "text-navy"
                  }`}
                  onMouseDown={(event) => event.preventDefault()}
                  onClick={() => goTo(suggestion.category.slug)}
                  onMouseEnter={() => setActiveIndex(index)}
                >
                  <span className="font-medium">{suggestion.category.name.ru}</span>
                  {suggestion.parent && (
                    <span className="block text-xs text-muted">{suggestion.parent.name.ru}</span>
                  )}
                </li>
              ))}
            </ul>
          )}
        </div>

        <Button type="submit" size="lg" className="shrink-0">
          {t.common.search}
        </Button>
      </form>
      {hint && (
        <p role="status" className="mt-2 text-sm text-accent-text">
          {hint}
        </p>
      )}
    </div>
  );
}