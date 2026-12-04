import { describe, expect, it } from "vitest";
import { getDictionary, OG_ALTERNATE_LOCALES, OG_LOCALE, UI_LOCALE } from "@/lib/i18n";

describe("локализация ru/tg (аудит H13, AGENTS.md п.7)", () => {
  it("tg-словарь покрывает все ключи ru и переведён", () => {
    const ru = getDictionary("ru");
    const tg = getDictionary("tg");

    expect(Object.keys(tg)).toEqual(Object.keys(ru));
    expect(Object.keys(tg.nav)).toEqual(Object.keys(ru.nav));
    expect(Object.keys(tg.common)).toEqual(Object.keys(ru.common));
    expect(tg.nav.categories).not.toBe(ru.nav.categories);
    expect(tg.common.currency).toBe("сомонӣ");
    expect(tg.badge.passportVerified).toBe("Шиноснома санҷида шуд");
  });

  it("неизвестная локаль не поддерживается типом, дефолт — ru", () => {
    expect(getDictionary().brand).toBe("Profi TJ");
  });

  it("текущая локаль UI — ru, и SEO не заявляет tg (B-M12)", () => {
    expect(UI_LOCALE).toBe("ru");
    expect(OG_LOCALE).toBe("ru_RU");
    expect(OG_ALTERNATE_LOCALES).toEqual([]);
  });
});