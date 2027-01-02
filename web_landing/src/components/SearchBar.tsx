"use client";

import { useId, useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import Button from "@/components/ui/Button";
import { searchServices } from "@/lib/catalog";
import { getDictionary } from "@/lib/i18n";
import { useCity } from "@/lib/use-city";
import { useTypedBeforeLoad } from "@/lib/use-typed-before-load";

/** Поисковая строка с автокомплитом услуг (фильтрует подкатегории каталога). Город — из шапки. */
export default function SearchBar() {
  const t = getDictionary();
  const router = useRouter();
  const citySlug = useCity();
  const listboxId = useId();
  const inputId = useId();
  const hintId = useId();

  const [query, setQuery] = useState("");
  const [open, setOpen] = useState(false);
  const [activeIndex, setActiveIndex] = useState(-1);
  const [hint, setHint] = useState<string | null>(null);

  const formRef = useTypedBeforeLoad((value) => setQuery(value("q")));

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
    if (!showList) {
      if ((event.key === "ArrowDown" || event.key === "ArrowUp") && suggestions.length > 0) {
        event.preventDefault();
        setOpen(true);
        setActiveIndex(event.key === "ArrowDown" ? 0 : suggestions.length - 1);
      }
      return;
    }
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
    <div className="w-full">
      <form
        ref={formRef}
        onSubmit={handleSubmit}
        role="search"
        aria-label="Поиск услуг Profi TJ"
        className="flex items-center gap-1.5 rounded-2xl border-[3px] border-navy bg-white p-1.5"
        onBlur={(event) => {
          if (!event.currentTarget.contains(event.relatedTarget as Node | null)) {
            setOpen(false);
          }
        }}
      >
        <div className="relative min-w-0 flex-1">
          <label htmlFor={inputId} className="sr-only">
            {t.common.search}
          </label>
          <input
            id={inputId}
            name="q"
            type="text"
            role="combobox"
            aria-expanded={showList}
            aria-controls={listboxId}
            aria-autocomplete="list"
            aria-describedby={hint ? hintId : undefined}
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
            className="w-full rounded-xl bg-white px-3 py-3 text-lg text-navy placeholder:text-muted"
          />
          {showList && (
            <ul
              id={listboxId}
              role="listbox"
              aria-label="Подходящие услуги"
              className="absolute left-0 right-0 top-full z-30 mt-3 max-h-72 max-sm:-right-14 overflow-auto rounded-xl border border-line bg-white py-1 shadow-lg"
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

        <Button type="submit" size="lg" className="shrink-0 max-sm:h-12 max-sm:w-12 max-sm:px-0">
          <svg
            aria-hidden="true"
            viewBox="0 0 20 20"
            fill="none"
            stroke="currentColor"
            strokeWidth="2.4"
            strokeLinecap="round"
            className="h-5 w-5 sm:hidden"
          >
            <circle cx="8.5" cy="8.5" r="5.5" />
            <path d="M13 13l4.500 4.500" />
          </svg>
          <span className="max-sm:sr-only">{t.common.search}</span>
        </Button>
      </form>
      {hint && (
        <p id={hintId} role="status" className="mt-2 text-sm text-accent-text">
          {hint}
        </p>
      )}
    </div>
  );
}