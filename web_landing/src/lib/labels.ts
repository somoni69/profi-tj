import type { PriceUnit } from "./types";

const UNIT_LABELS: Record<PriceUnit, string> = {
  project: "за работу",
  hour: "в час",
  m2: "за м²",
  item: "за шт.",
};

/**
 * Подпись единицы цены. Значение приходит из API без рантайм-проверки, поэтому
 * неизвестная единица даёт пустую строку, а не падение и не «undefined».
 */
export function priceUnitLabel(unit: string): string {
  return UNIT_LABELS[unit as PriceUnit] ?? "";
}

/** Русское склонение: 1 отзыв, 2 отзыва, 5 отзывов, 11 отзывов. */
export function pluralRu(count: number, one: string, few: string, many: string): string {
  const mod100 = Math.abs(count) % 100;
  const mod10 = mod100 % 10;
  if (mod100 >= 11 && mod100 <= 14) return many;
  if (mod10 === 1) return one;
  if (mod10 >= 2 && mod10 <= 4) return few;
  return many;
}

export function experienceLabel(years: number): string {
  return years > 0 ? `${years} ${pluralRu(years, "год", "года", "лет")} опыта` : "Опыт не указан";
}

export function reviewsLabel(count: number): string {
  return `${count} ${pluralRu(count, "отзыв", "отзыва", "отзывов")}`;
}

export function ordersLabel(count: number): string {
  return `${count} ${pluralRu(count, "выполненный заказ", "выполненных заказа", "выполненных заказов")}`;
}

/** Без отзывов рейтинг в базе — 0.00: «0.0» читалось бы как худшая оценка. */
export function ratingLabel(ratingAvg: string | number, reviewsCount: number): string | null {
  const rating = Number(ratingAvg);
  return reviewsCount > 0 && Number.isFinite(rating) ? rating.toFixed(1) : null;
}
