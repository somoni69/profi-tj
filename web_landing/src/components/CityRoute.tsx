import type { CSSProperties } from "react";
import Link from "next/link";
import { findCity } from "@/lib/catalog";

/** С севера на юг, как едут по трассе; между Истаравшаном и Душанбе перевалы. */
const ROUTE = ["kanibadam", "khujand", "istaravshan", "dushanbe", "bokhtar", "kulob"]
  .map(findCity)
  .filter((city) => city !== undefined);

/** Положение остановок на рисунке шириной 1200. */
const STOPS = [20, 210, 400, 790, 960, 1110];

export default function CityRoute() {
  return (
    <div>
      <svg
        viewBox="0 0 1200 230"
        aria-hidden="true"
        className="block h-auto w-full max-lg:hidden"
        fill="none"
        stroke="var(--color-navy)"
        strokeWidth="3"
        strokeLinejoin="round"
        strokeLinecap="round"
      >
        <path d="M430 200L520 92L556 124L604 22L660 104L690 76L770 200Z" fill="#cbd4dc" />
        <path d="M604 22L574 84L592 94L606 74L624 92L650 90ZM520 92L494 124L512 130L524 116L546 116ZM690 76L672 118L692 106L716 116Z" fill="#fff" />
        <path d="M930 200L980 150L1014 172L1050 138L1104 200Z" fill="#dfe5ea" />
        <path d="M150 200L190 170L222 186L258 160L300 200Z" fill="#dfe5ea" />
        <path d="M8 200H470M738 200H1192" strokeWidth="7" />
        <path d="M486 200H730" strokeWidth="7" strokeDasharray="2 18" />
        <path d="M452 200Q452 172 470 172Q488 172 488 200ZM720 200Q720 172 738 172Q756 172 756 200Z" fill="var(--color-navy)" />
        {ROUTE.map((city, index) => (
          <circle
            key={city.slug}
            cx={STOPS[index]}
            cy="200"
            r={city.slug === "dushanbe" ? 17 : 12}
            fill="#fff"
            strokeWidth="6"
          />
        ))}
      </svg>
      <ul className="flex flex-col max-lg:border-l-[5px] max-lg:border-navy max-lg:pl-6 lg:relative lg:h-32">
        {ROUTE.map((city, index) => (
          <li
            key={city.slug}
            style={{ "--x": `${((STOPS[index] - 14) / 1200) * 100}%` } as CSSProperties}
            className="max-lg:relative max-lg:py-2.5 max-lg:before:absolute max-lg:before:-left-[2.15rem] max-lg:before:top-5 max-lg:before:size-4 max-lg:before:rounded-full max-lg:before:border-4 max-lg:before:border-navy max-lg:before:bg-white lg:absolute lg:left-(--x) lg:top-3"
          >
            <Link
              href={`/${city.slug}/santehnika-i-elektrika`}
              className="text-3xl font-bold tracking-tight text-navy transition-colors hover:text-primary lg:text-2xl"
            >
              {city.name.ru}
            </Link>
            {city.districts.length > 0 && (
              <p className="mt-1 max-w-52 text-sm lg:max-w-36 leading-snug text-muted">
                {city.districts.map((district) => district.name.ru).join(", ")}
              </p>
            )}
          </li>
        ))}
      </ul>
    </div>
  );
}
