import CityLink from "@/components/CityLink";
import type { ReactNode, SVGProps } from "react";

export const INK = "var(--color-navy)";
export const RED = "var(--color-primary)";
export const WATER = "#bcd3e4";

/** Единая линия всех рисунков: контур графитом, заливка — точечно. */
export const LINE: SVGProps<SVGSVGElement> = {
  fill: "none",
  stroke: INK,
  strokeWidth: 3,
  strokeLinecap: "round",
  strokeLinejoin: "round",
  "aria-hidden": true,
};

export const ROOM_W = 420;
export const ROOM_H = 300;

interface SpotProps {
  /** Slug услуги. */
  slug: string;
  citySlug?: string;
  /** Жалоба жильца: видна на рисунке. */
  label: string;
  /** Название услуги: для скринридера и подсказки. */
  service: string;
  /** Рамка предмета в координатах комнаты. */
  box: [x: number, y: number, w: number, h: number];
  /** Верхний угол подписи в координатах комнаты: левый, а с `end` — правый. */
  at: [x: number, y: number];
  /** Подпись растёт влево: для вещей у правой стены, чтобы её не обрезало. */
  end?: boolean;
  children: ReactNode;
}

const pct = (value: number) => `${value * 100}%`;

/** Сломанная вещь: сам предмет — ссылка на услугу. Рисуется в координатах комнаты. */
export function Spot({ slug, citySlug, label, service, box, at, end = false, children }: SpotProps) {
  const [x, y, w, h] = box;
  return (
    <CityLink
      slug={slug}
      citySlug={citySlug}
      title={service}
      aria-label={`${label}: ${service}`}
      className="spot absolute z-10 block rounded-lg"
      style={{
        left: pct(x / ROOM_W),
        top: pct(y / ROOM_H),
        width: pct(w / ROOM_W),
        height: pct(h / ROOM_H),
      }}
    >
      <svg viewBox={box.join(" ")} {...LINE} className="spot-thing h-full w-full overflow-visible">
        {children}
      </svg>
      <span
        className="spot-label"
        style={{
          [end ? "right" : "left"]: pct((end ? x + w - at[0] : at[0] - x) / w),
          top: pct((at[1] - y) / h),
        }}
      >
        {label}
      </span>
    </CityLink>
  );
}

export function Room({
  wall,
  scene,
  children,
}: {
  wall: string;
  scene: ReactNode;
  children: ReactNode;
}) {
  return (
    <div className="relative aspect-[420/300] overflow-hidden" style={{ background: wall }}>
      <svg
        viewBox={`0 0 ${ROOM_W} ${ROOM_H}`}
        {...LINE}
        className="absolute inset-0 h-full w-full"
      >
        <rect x="-5" y="262" width="430" height="45" fill="#cfd4da" />
        {scene}
      </svg>
      {children}
    </div>
  );
}
