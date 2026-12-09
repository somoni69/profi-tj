import { describe, expect, it } from "vitest";
import { priceUnitLabel } from "@/lib/labels";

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
