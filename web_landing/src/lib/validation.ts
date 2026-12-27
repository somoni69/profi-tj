/** Валидация формы предрегистрации мастера (клиент + route handler). */

import { findCategory, findCity } from "./catalog";
import type { ClientRequest, MasterLead } from "./types";

export interface MasterLeadInput {
  name: string;
  phone: string;
  city_slug: string;
  category_slug: string;
  experience_years: string; // из инпута приходит строкой
  comment: string;
}

export type MasterLeadErrors = Partial<Record<keyof MasterLeadInput, string>>;

/**
 * Нормализует телефон к формату +992XXXXXXXXX (9 цифр после кода).
 * Принимает: «+992 90 123 45 67», «992901234567», «901234567», «(90) 123-45-67».
 * Возвращает null, если формат не приводится к валидному.
 */
export function normalizePhone(input: string): string | null {
  let digits = input.replace(/\D/g, "");
  if (digits.startsWith("992")) digits = digits.slice(3);
  if (digits.length !== 9) return null;
  // Мобильные/городские номера РТ: первая цифра 0-9 допустима, но не 0 у мобильных.
  return `+992${digits}`;
}

/**
 * Маска ввода: пользователь печатает что угодно — оставляем «+992 » и до 9 цифр,
 * группируя 2-3-2-2: «+992 90 123 45 67».
 */
export function formatPhoneInput(input: string): string {
  let digits = input.replace(/\D/g, "");
  if (digits.startsWith("992")) digits = digits.slice(3);
  digits = digits.slice(0, 9);
  if (digits.length === 0) return "+992 ";
  const parts = [
    digits.slice(0, 2),
    digits.slice(2, 5),
    digits.slice(5, 7),
    digits.slice(7, 9),
  ].filter(Boolean);
  return `+992 ${parts.join(" ")}`;
}

export function validateMasterLead(input: MasterLeadInput): MasterLeadErrors {
  const errors: MasterLeadErrors = {};

  const name = input.name.trim();
  if (name.length < 2) {
    errors.name = "Укажите имя (минимум 2 символа)";
  } else if (name.length > 120) {
    errors.name = "Имя слишком длинное (максимум 120 символов)";
  }

  if (!normalizePhone(input.phone)) {
    errors.phone = "Введите номер в формате +992 XX XXX XX XX (9 цифр)";
  }

  if (!input.city_slug || !findCity(input.city_slug)) {
    errors.city_slug = "Выберите город";
  }

  if (!input.category_slug || !findCategory(input.category_slug)) {
    errors.category_slug = "Выберите категорию услуг";
  }

  // Опыт опционален по контракту (аудит M27): пустое поле допустимо.
  const experience = Number(input.experience_years);
  if (
    input.experience_years.trim() !== "" &&
    (!Number.isInteger(experience) || experience < 0 || experience > 60)
  ) {
    errors.experience_years = "Укажите опыт в годах (целое число от 0 до 60)";
  }

  if (input.comment.length > 500) {
    errors.comment = "Комментарий слишком длинный (максимум 500 символов)";
  }

  return errors;
}

/** Приводит валидный ввод к MasterLead или возвращает null. */
export function toMasterLead(input: MasterLeadInput): MasterLead | null {
  if (Object.keys(validateMasterLead(input)).length > 0) return null;
  const phone = normalizePhone(input.phone)!;
  return {
    name: input.name.trim(),
    phone,
    city_slug: input.city_slug,
    category_slug: input.category_slug,
    experience_years: input.experience_years.trim() === "" ? undefined : Number(input.experience_years),
    comment: input.comment.trim() || undefined,
  };
}

/** Валидация уже нормализованного payload на сервере (route handler). */
export function isValidMasterLeadPayload(payload: unknown): payload is MasterLead {
  return masterLeadFromPayload(payload) !== null;
}

/**
 * Принимает произвольный payload от клиента и возвращает нормализованную
 * заявку (телефон в формате +992XXXXXXXXX, только разрешённые поля) либо
 * null, если payload некорректен. Наружу отдаём результат этой функции —
 * сырой payload клиента в бэкенд уходить не должен.
 */
export function masterLeadFromPayload(payload: unknown): MasterLead | null {
  if (typeof payload !== "object" || payload === null) return null;
  const p = payload as Record<string, unknown>;
  if (
    typeof p.name !== "string" ||
    typeof p.phone !== "string" ||
    typeof p.city_slug !== "string" ||
    typeof p.category_slug !== "string"
  ) {
    return null;
  }
  if (p.experience_years !== undefined && typeof p.experience_years !== "number") return null;
  if (p.comment !== undefined && typeof p.comment !== "string") return null;

  const lead = toMasterLead({
    name: p.name,
    phone: p.phone,
    city_slug: p.city_slug,
    category_slug: p.category_slug,
    experience_years: p.experience_years === undefined ? "" : String(p.experience_years),
    comment: typeof p.comment === "string" ? p.comment : "",
  });

  return lead;
}

export const MAX_REQUEST_DESCRIPTION = 1000;

export type ClientRequestErrors = Partial<Record<"description" | "phone", string>>;

export function validateClientRequest(input: {
  description: string;
  phone: string;
}): ClientRequestErrors {
  const errors: ClientRequestErrors = {};
  const length = input.description.trim().length;
  if (length < 5) {
    errors.description = "Опишите в двух словах, что нужно";
  } else if (length > MAX_REQUEST_DESCRIPTION) {
    errors.description = `Слишком длинно (максимум ${MAX_REQUEST_DESCRIPTION} символов)`;
  }
  if (!normalizePhone(input.phone)) {
    errors.phone = "Введите номер в формате +992 XX XXX XX XX (9 цифр)";
  }
  return errors;
}

/** Заявка заказчика из произвольного payload: только проверенные поля либо null. */
export function clientRequestFromPayload(payload: unknown): ClientRequest | null {
  if (typeof payload !== "object" || payload === null) return null;
  const { phone, city_slug, category_slug, description } = payload as Record<string, unknown>;
  if (
    typeof phone !== "string" ||
    typeof city_slug !== "string" ||
    typeof category_slug !== "string" ||
    typeof description !== "string" ||
    !findCity(city_slug) ||
    !findCategory(category_slug) ||
    Object.keys(validateClientRequest({ description, phone })).length > 0
  ) {
    return null;
  }
  return {
    phone: normalizePhone(phone)!,
    city_slug,
    category_slug,
    description: description.trim(),
  };
}
