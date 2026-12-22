import { describe, expect, it } from "vitest";
import { experienceLabel, priceUnitLabel, ratingLabel, reviewsLabel } from "@/lib/labels";

describe("priceUnitLabel", () => {
  it("отдаёт подпись для известных единиц", () => {
    expect(priceUnitLabel("project")).toBe("за работу");
    expect(priceUnitLabel("hour")).toBe("в час");
    expect(priceUnitLabel("m2")).toBe("за м²");
    expect(priceUnitLabel("item")).toBe("за шт.");
  });

  it("неизвестная единица из API даёт пустую строку, а не падение", () => {
    expect(priceUnitLabel("shift")).toBe("");
    expect(priceUnitLabel("")).toBe("");
  });
});

describe("подписи анкеты", () => {
  it("склоняет числительные", () => {
    expect([1, 2, 5, 11, 21, 112].map(reviewsLabel)).toEqual([
      "1 отзыв",
      "2 отзыва",
      "5 отзывов",
      "11 отзывов",
      "21 отзыв",
      "112 отзывов",
    ]);
    expect(experienceLabel(1)).toBe("1 год опыта");
    expect(experienceLabel(0)).toBe("Опыт не указан");
  });

  it("без отзывов рейтинга нет, а не 0.0", () => {
    expect(ratingLabel("0.00", 0)).toBeNull();
    expect(ratingLabel("4.90", 3)).toBe("4.9");
  });
});
