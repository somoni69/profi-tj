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
