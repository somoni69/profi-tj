import type { ReactNode } from "react";
import { INK, LINE, RED, WATER } from "@/components/house/Spot";

/** Рисунки направлений той же линией, что дом: красное то, что нужно чинить. */
const ICONS: Record<string, ReactNode> = {
  "santehnika-i-elektrika": (
    <>
      <path d="M30 78V44Q30 26 48 26H66Q84 26 84 44V54" strokeWidth="21" strokeLinecap="butt" />
      <path d="M30 77V44Q30 26 48 26H66Q84 26 84 44V52.5" stroke={RED} strokeWidth="15" strokeLinecap="butt" />
      <path d="M14 14H46" strokeWidth="11" />
      <path d="M14 14H46" stroke={RED} strokeWidth="5" />
      <path d="M10 80H52" strokeWidth="5" />
      <path className="drip" d="M84 62Q75 75 84 80Q93 75 84 62Z" fill={WATER} strokeWidth="2" />
    </>
  ),
  "remont-bytovoy-tehniki": (
    <>
      <rect x="16" y="6" width="74" height="80" rx="8" fill="#fff" />
      <path d="M16 24H90" />
      <circle cx="28" cy="15" r="2.5" fill={INK} stroke="none" />
      <path d="M62 15H80" />
      <circle cx="53" cy="55" r="23" fill={RED} />
      <circle cx="53" cy="55" r="14" fill="#fff" />
      <path d="M40 58Q47 51 53 57Q60 63 66 56" stroke={RED} />
    </>
  ),
  klining: (
    <>
      <path d="M20 42H78L71 86H27Z" fill={RED} />
      <path d="M22 42Q49 2 76 42" />
      <path d="M16 42H82" strokeWidth="6" />
      <circle cx="86" cy="22" r="8" fill="#fff" />
      <circle cx="97" cy="40" r="5" fill="#fff" />
      <circle cx="12" cy="20" r="6" fill="#fff" />
      <path d="M38 56L41 74" stroke="#fff" />
    </>
  ),
  "usto-na-chas": (
    <>
      <path d="M46 34L22 84" strokeWidth="15" />
      <path d="M46 34L22 84" stroke="#fff" strokeWidth="9" />
      <path d="M28 10L74 32Q88 34 94 48L82 54Q76 46 66 46L22 25Z" fill={RED} />
    </>
  ),
  "repetitory-i-avtoinstruktory": (
    <>
      <rect x="8" y="8" width="88" height="60" rx="4" fill={RED} />
      <path d="M24 30L34 42M34 30L24 42M46 32H58M46 40H58M76 26L68 42H84M79 36V50" stroke="#fff" strokeWidth="4" />
      <path d="M4 74H100" strokeWidth="6" />
      <path d="M22 78L14 88M82 78L90 88" />
    </>
  ),
};

export default function CategoryIcon({ slug, className }: { slug: string; className?: string }) {
  const icon = ICONS[slug];
  if (!icon) return null;
  return (
    <svg viewBox="0 0 106 92" {...LINE} className={className}>
      {icon}
    </svg>
  );
}
