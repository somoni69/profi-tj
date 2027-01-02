"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import CityPicker from "@/components/CityPicker";
import { ButtonLink } from "@/components/ui/Button";
import Logo from "@/components/Logo";
import { findCity } from "@/lib/catalog";
import { getDictionary } from "@/lib/i18n";

/** Секции главной, за которыми следит меню. */
const SECTIONS = ["how-it-works", "request", "categories"] as const;

/**
 * Плавающая шапка. Наверху страницы сливается с фоном, при прокрутке
 * собирается в «остров» с тем же контуром, что у поиска и дома.
 * Плашка в меню ездит за курсором, а без него стоит на текущей секции.
 */
export default function Header() {
  const t = getDictionary();
  const pathname = usePathname();
  const [open, setOpen] = useState(false);
  const [scrolled, setScrolled] = useState(false);
  const [section, setSection] = useState<string | null>(null);
  const [hovered, setHovered] = useState<string | null>(null);
  const navRef = useRef<HTMLElement>(null);
  const pillRef = useRef<HTMLSpanElement>(null);
  const toggleRef = useRef<HTMLButtonElement>(null);

  const links = [
    { id: "how-it-works", label: t.nav.howItWorks, href: "/#how-it-works" },
    // На страницах города и услуги форма своя: там город и услуга уже известны.
    {
      id: "request",
      label: t.common.leaveRequest,
      href: findCity(pathname?.split("/")[1] ?? "") ? `${pathname}#request` : "/#request",
    },
    { id: "categories", label: t.nav.categories, href: "/#categories" },
  ];
  const current = pathname === "/" ? section : null;
  const marked = hovered ?? current;

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 24);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  useEffect(() => {
    if (pathname !== "/" || typeof IntersectionObserver === "undefined") return;
    // Тонкая полоса посередине экрана: текущая секция — та, что её пересекает.
    const observer = new IntersectionObserver(
      (entries) => {
        for (const { isIntersecting, target } of entries) {
          setSection((prev) => (isIntersecting ? target.id : prev === target.id ? null : prev));
        }
      },
      { rootMargin: "-45% 0px -54% 0px" },
    );
    for (const id of SECTIONS) {
      const element = document.getElementById(id);
      if (element) observer.observe(element);
    }
    return () => observer.disconnect();
  }, [pathname]);

  useEffect(() => {
    const pill = pillRef.current;
    const link = navRef.current?.querySelector<HTMLElement>(`[data-section="${marked}"]`);
    if (!pill) return;
    pill.style.opacity = link ? "1" : "0";
    if (link) {
      pill.style.width = `${link.offsetWidth}px`;
      pill.style.transform = `translateX(${link.offsetLeft}px)`;
    }
  }, [marked]);

  useEffect(() => {
    if (!open) return;
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") {
        setOpen(false);
        toggleRef.current?.focus({ preventScroll: true });
      }
    };
    // Меню закрывается само, если экран стал широким: иначе страница осталась бы
    // без прокрутки, а кнопка закрытия уже скрыта.
    const wide = window.matchMedia?.("(min-width: 64rem)");
    const onWide = () => setOpen(false);
    document.addEventListener("keydown", onKeyDown);
    wide?.addEventListener("change", onWide);
    document.documentElement.style.overflow = "hidden";
    return () => {
      document.removeEventListener("keydown", onKeyDown);
      wide?.removeEventListener("change", onWide);
      document.documentElement.style.overflow = "";
    };
  }, [open]);

  const island = scrolled || open;

  return (
    <header className="pointer-events-none sticky top-0 z-40 h-20 px-2 pt-2 sm:px-4 sm:pt-3">
      <div
        className={`pointer-events-auto mx-auto flex h-16 items-center justify-between gap-2 rounded-2xl sm:gap-4 border-[3px] transition-[max-width,padding,background-color,border-color,box-shadow] duration-300 ease-out motion-reduce:transition-none ${
          island
            ? "max-w-[58rem] border-navy pl-3 pr-2 sm:pl-4 bg-white shadow-[0_18px_40px_-22px_rgb(23_25_29/0.55)]"
            : "max-w-[78rem] border-transparent px-[5px]"
        }`}
      >
        <Link
          href="/"
          className="shrink-0 rounded-lg"
          aria-label="Profi TJ — на главную"
          onClick={() => setOpen(false)}
        >
          <Logo className="h-9 w-auto" />
        </Link>

        <nav
          ref={navRef}
          aria-label="Основная навигация"
          className="relative hidden shrink-0 items-center lg:flex"
          onMouseLeave={() => setHovered(null)}
        >
          <span
            ref={pillRef}
            aria-hidden="true"
            className="absolute inset-y-0 left-0 rounded-xl bg-navy opacity-0 transition-[transform,width,opacity] duration-300 ease-out motion-reduce:transition-none"
          />
          {links.map((link) => (
            <Link
              key={link.id}
              href={link.href}
              data-section={link.id}
              aria-current={current === link.id ? "location" : undefined}
              onMouseEnter={() => setHovered(link.id)}
              onFocus={() => setHovered(link.id)}
              onBlur={() => setHovered(null)}
              className={`relative whitespace-nowrap rounded-xl px-4 py-2.5 text-[0.95rem] font-semibold transition-colors duration-200 ${
                marked === link.id ? "text-white" : "text-navy"
              }`}
            >
              {link.label}
            </Link>
          ))}
        </nav>

        <div className="flex min-w-0 items-center gap-2 sm:gap-3">
          <CityPicker />

          <div className="hidden shrink-0 md:block">
            <ButtonLink href="/master" variant="accent" className="group h-11 whitespace-nowrap">
              {t.common.becomeMaster}
              <svg
                aria-hidden="true"
                viewBox="0 0 20 20"
                fill="none"
                stroke="currentColor"
                strokeWidth="2.2"
                strokeLinecap="round"
                strokeLinejoin="round"
                className="h-4 w-4 transition-transform duration-200 group-hover:translate-x-1 motion-reduce:transition-none"
              >
                <path d="M4 10h12M11 5l5 5-5 5" />
              </svg>
            </ButtonLink>
          </div>

          <button
            ref={toggleRef}
            type="button"
            className="relative h-11 w-11 shrink-0 rounded-xl bg-navy text-white lg:hidden"
            aria-expanded={open}
            aria-controls="mobile-menu"
            aria-label={open ? "Закрыть меню" : "Открыть меню"}
            onClick={() => setOpen((value) => !value)}
          >
            <span
              aria-hidden="true"
              className={`absolute left-3 h-0.5 w-5 rounded-full bg-current transition-[top,rotate] duration-200 motion-reduce:transition-none ${open ? "top-[1.3rem] rotate-45" : "top-[1.05rem]"}`}
            />
            <span
              aria-hidden="true"
              className={`absolute left-3 h-0.5 w-5 rounded-full bg-current transition-[top,rotate] duration-200 motion-reduce:transition-none ${open ? "top-[1.3rem] -rotate-45" : "top-[1.55rem]"}`}
            />
          </button>
        </div>
      </div>

      {open && (
        <nav
          id="mobile-menu"
          aria-label="Мобильная навигация"
          className="menu-in pointer-events-auto fixed inset-0 -z-10 overflow-y-auto bg-navy px-5 pb-8 pt-28 text-white lg:hidden"
        >
          {/* Любая ссылка меню, включая кнопку «Стать мастером», закрывает его. */}
          <ul
            className="flex min-h-full flex-col"
            onClick={(event) => {
              if ((event.target as HTMLElement).closest("a")) setOpen(false);
            }}
          >
            {links.map((link) => (
              <li key={link.id}>
                <Link
                  href={link.href}
                  className="block py-3 text-[2.5rem] font-bold leading-none tracking-[-0.035em]"
                >
                  {link.label}
                </Link>
              </li>
            ))}
            <li className="mt-auto pt-10">
              <ButtonLink href="/master" variant="light" size="lg" className="w-full">
                {t.common.becomeMaster}
              </ButtonLink>
            </li>
          </ul>
        </nav>
      )}
    </header>
  );
}
