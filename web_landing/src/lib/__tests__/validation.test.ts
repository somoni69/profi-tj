import { describe, expect, it } from "vitest";
import {
  formatPhoneInput,
  isValidMasterLeadPayload,
  normalizePhone,
  toMasterLead,
  validateMasterLead,
  type MasterLeadInput,
} from "@/lib/validation";

const VALID: MasterLeadInput = {
  name: "Далер",
  phone: "+992 90 123 45 67",
  city_slug: "dushanbe",
  category_slug: "santekhniki",
  experience_years: "5",
  comment: "Работаю по всему городу",
};

describe("телефон +992", () => {
  it("нормализует разные форматы к +992XXXXXXXXX", () => {
    expect(normalizePhone("+992 90 123 45 67")).toBe("+992901234567");
    expect(normalizePhone("992901234567")).toBe("+992901234567");
    expect(normalizePhone("901234567")).toBe("+992901234567");
    expect(normalizePhone("(90) 123-45-67")).toBe("+992901234567");
    expect(normalizePhone("+992 (90) 123 45 67")).toBe("+992901234567");
  });

  it("отклоняет неверную длину и мусор", () => {
    expect(normalizePhone("")).toBeNull();
    expect(normalizePhone("+992 90 123 45")).toBeNull(); // 8 цифр
    expect(normalizePhone("+992 90 123 45 678")).toBeNull(); // 10 цифр
    expect(normalizePhone("abc")).toBeNull();
    expect(normalizePhone("+7 900 123 45 67")).toBeNull(); // не РТ: 10 цифр после срезки
  });

  it("маска группирует 2-3-4 и обрезает лишнее", () => {
    expect(formatPhoneInput("+992901234567")).toBe("+992 90 123 45 67");
    expect(formatPhoneInput("901234567")).toBe("+992 90 123 45 67");
    expect(formatPhoneInput("9012345678999")).toBe("+992 90 123 45 67");
    expect(formatPhoneInput("abc")).toBe("+992 ");
    expect(formatPhoneInput("9")).toBe("+992 9");
    // Номер целиком вставили в поле, где код уже стоит.
    expect(formatPhoneInput("+992 +992901234567")).toBe("+992 90 123 45 67");
    expect(formatPhoneInput("+992 00992 90 123 45 67")).toBe("+992 90 123 45 67");
    expect(formatPhoneInput("00992901234567")).toBe("+992 90 123 45 67");
    // Номер, который сам начинается на 99 2, не трогаем.
    expect(formatPhoneInput("+992 99 290 12 34")).toBe("+992 99 290 12 34");
    expect(formatPhoneInput("901")).toBe("+992 90 1");
  });
});

describe("валидация формы мастера", () => {
  it("валидный ввод не даёт ошибок", () => {
    expect(validateMasterLead(VALID)).toEqual({});
  });

  it("обязательные поля: имя, телефон, город, категория (опыт опционален, M27)", () => {
    const errors = validateMasterLead({
      name: "",
      phone: "",
      city_slug: "",
      category_slug: "",
      experience_years: "",
      comment: "",
    });
    expect(Object.keys(errors).sort()).toEqual(
      ["category_slug", "city_slug", "name", "phone"].sort(),
    );
  });

  it("пустой опыт допустим и не попадает в payload (M27)", () => {
    expect(validateMasterLead({ ...VALID, experience_years: "" })).toEqual({});
    expect(toMasterLead({ ...VALID, experience_years: "" })?.experience_years).toBeUndefined();
  });

  it("имя минимум 2 символа, максимум 120", () => {
    expect(validateMasterLead({ ...VALID, name: "Я" }).name).toBeDefined();
    expect(validateMasterLead({ ...VALID, name: "А".repeat(121) }).name).toBeDefined();
    expect(validateMasterLead({ ...VALID, name: "  Фирдавс  " }).name).toBeUndefined();
  });

  it("город и категория должны быть из каталога", () => {
    expect(validateMasterLead({ ...VALID, city_slug: "moscow" }).city_slug).toBeDefined();
    expect(validateMasterLead({ ...VALID, category_slug: "kvantovyy-remont" }).category_slug).toBeDefined();
    expect(validateMasterLead({ ...VALID, category_slug: "klining" }).category_slug).toBeUndefined();
  });

  it("опыт — целое число 0..60", () => {
    expect(validateMasterLead({ ...VALID, experience_years: "0" })).toEqual({});
    expect(validateMasterLead({ ...VALID, experience_years: "60" })).toEqual({});
    expect(validateMasterLead({ ...VALID, experience_years: "-1" }).experience_years).toBeDefined();
    expect(validateMasterLead({ ...VALID, experience_years: "61" }).experience_years).toBeDefined();
    expect(validateMasterLead({ ...VALID, experience_years: "abc" }).experience_years).toBeDefined();
    expect(validateMasterLead({ ...VALID, experience_years: "2.5" }).experience_years).toBeDefined();
  });

  it("комментарий необязателен, но ограничен 500 символов", () => {
    expect(validateMasterLead({ ...VALID, comment: "" })).toEqual({});
    expect(validateMasterLead({ ...VALID, comment: "я".repeat(501) }).comment).toBeDefined();
  });

  it("toMasterLead нормализует payload или возвращает null", () => {
    const lead = toMasterLead({ ...VALID, name: "  Далер  ", comment: "  " });
    expect(lead).toEqual({
      name: "Далер",
      phone: "+992901234567",
      city_slug: "dushanbe",
      category_slug: "santekhniki",
      experience_years: 5,
      comment: undefined,
    });
    expect(toMasterLead({ ...VALID, phone: "123" })).toBeNull();
  });
});

describe("серверная валидация payload (route handler)", () => {
  it("принимает корректный MasterLead", () => {
    expect(
      isValidMasterLeadPayload({
        name: "Далер",
        phone: "+992901234567",
        city_slug: "dushanbe",
        category_slug: "santekhniki",
        experience_years: 5,
      }),
    ).toBe(true);
  });

  it("отклоняет мусор, неверные типы и невалидный телефон", () => {
    expect(isValidMasterLeadPayload(null)).toBe(false);
    expect(isValidMasterLeadPayload("строка")).toBe(false);
    expect(isValidMasterLeadPayload({})).toBe(false);
    expect(
      isValidMasterLeadPayload({
        name: "Далер",
        phone: "+99290123",
        city_slug: "dushanbe",
        category_slug: "santekhniki",
        experience_years: 5,
      }),
    ).toBe(false);
    expect(
      isValidMasterLeadPayload({
        name: "Далер",
        phone: "+992901234567",
        city_slug: "dushanbe",
        category_slug: "santekhniki",
        experience_years: "5",
      }),
    ).toBe(false);
  });
});