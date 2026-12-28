/**
 * Телефон и поля заявки заказчика — без импорта каталога: форма на посадочных
 * страницах берёт только это, и каталог услуг не попадает в их клиентский JS.
 */

/** Цифры номера без кода страны. Код убираем дважды: в поле он уже стоит, а вставляют номер целиком. */
function localDigits(input: string): string {
  const digits = input.replace(/\D/g, "").replace(/^992/, "");
  return digits.replace(/^(?:00)?992(?=\d{9}$)/, "");
}

/**
 * Нормализует телефон к формату +992XXXXXXXXX (9 цифр после кода).
 * Принимает: «+992 90 123 45 67», «992901234567», «901234567», «(90) 123-45-67».
 * Возвращает null, если формат не приводится к валидному.
 */
export function normalizePhone(input: string): string | null {
  const digits = localDigits(input);
  if (digits.length !== 9) return null;
  // Мобильные/городские номера РТ: первая цифра 0-9 допустима, но не 0 у мобильных.
  return `+992${digits}`;
}

/**
 * Маска ввода: пользователь печатает что угодно — оставляем «+992 » и до 9 цифр,
 * группируя 2-3-2-2: «+992 90 123 45 67».
 */
export function formatPhoneInput(input: string): string {
  const digits = localDigits(input).slice(0, 9);
  if (digits.length === 0) return "+992 ";
  const parts = [
    digits.slice(0, 2),
    digits.slice(2, 5),
    digits.slice(5, 7),
    digits.slice(7, 9),
  ].filter(Boolean);
  return `+992 ${parts.join(" ")}`;
}

export const PHONE_HINT = "Код +992 уже вписан, нужны 9 цифр";

export const MAX_REQUEST_DESCRIPTION = 1000;

/** Описание с припиской для администратора: отдельного поля под неё в API нет. */
export function addNote(description: string, note?: string): string {
  return note ? `${description.trim()}\n\n${note}` : description.trim();
}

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
