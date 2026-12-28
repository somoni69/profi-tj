"use client";

import Link from "next/link";
import { useState } from "react";
import FormResult from "@/components/FormResult";
import Button from "@/components/ui/Button";
import Input, { Select, Textarea } from "@/components/ui/Input";
import { getTelegramUrl } from "@/lib/config";
import {
  MAX_REQUEST_DESCRIPTION,
  PHONE_HINT,
  addNote,
  formatPhoneInput,
  normalizePhone,
  validateClientRequest,
  type ClientRequestErrors,
} from "@/lib/form-input";
import { submitForm } from "@/lib/submit-form";
import type { LeadSubmitResult } from "@/lib/types";
import { useTypedBeforeLoad } from "@/lib/use-typed-before-load";

interface ClientRequestFormProps {
  citySlug: string;
  /** Города для выбора — там, где город не задан страницей. */
  cities?: { slug: string; name: string }[];
  onCityChange?: (slug: string) => void;
  /** Услуга страницы. Без неё форма показывает список `services`. */
  categorySlug?: string;
  services?: { label: string; options: { slug: string; name: string }[] }[];
  /** Угадывает услугу по описанию, пока человек не выбрал её сам. */
  suggest?: (description: string) => string | undefined;
  /** Что администратор должен знать кроме слов клиента: какого мастера он выбрал. */
  note?: string;
}

type FormErrors = ClientRequestErrors & { category_slug?: string };

/** Заявка заказчика: описание и телефон. Город и услуга известны из страницы либо выбираются. */
export default function ClientRequestForm({
  citySlug,
  cities,
  onCityChange,
  categorySlug,
  services = [],
  suggest,
  note,
}: ClientRequestFormProps) {
  const [description, setDescription] = useState("");
  const [phone, setPhone] = useState("+992 ");
  const [trap, setTrap] = useState("");
  const [picked, setPicked] = useState<string | null>(null);
  const [errors, setErrors] = useState<FormErrors>({});
  const [submitting, setSubmitting] = useState(false);
  const [result, setResult] = useState<LeadSubmitResult | null>(null);
  const telegramUrl = getTelegramUrl();
  const guessed = picked === null ? suggest?.(description) : undefined;
  const category = categorySlug ?? picked ?? guessed ?? "";
  const formRef = useTypedBeforeLoad((value) => {
    setDescription(value("description"));
    setPhone(formatPhoneInput(value("phone")));
    setTrap(value("trap_field"));
    if (!categorySlug && value("category_slug")) setPicked(value("category_slug"));
    if (value("city_slug") !== citySlug) onCityChange?.(value("city_slug"));
  });

  async function handleSubmit(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const { description: descriptionError, phone: phoneError } = validateClientRequest({
      description,
      phone,
    });
    // Порядок как на экране: фокус уходит на первое поле с ошибкой.
    const nextErrors: FormErrors = {
      ...(descriptionError && { description: descriptionError }),
      ...(!category && { category_slug: "Выберите услугу" }),
      ...(phoneError && { phone: phoneError }),
    };
    setErrors(nextErrors);
    const firstInvalid = Object.keys(nextErrors)[0];
    if (firstInvalid) {
      event.currentTarget.querySelector<HTMLElement>(`[name="${firstInvalid}"]`)?.focus();
      return;
    }

    setSubmitting(true);
    setResult(null);
    setResult(
      await submitForm("/api/requests", {
        phone: normalizePhone(phone),
        city_slug: citySlug,
        category_slug: category,
        description: addNote(description, note),
        trap_field: trap,
      }),
    );
    setSubmitting(false);
  }

  if (result?.status === "submitted") {
    return (
      <FormResult>
        <h3 className="text-2xl font-bold tracking-tight text-success-text">Заявка у нас</h3>
        <p className="mt-2 leading-relaxed text-navy">
          Подберём мастера и позвоним вам на {phone.trim()}. Если номер с ошибкой, отправьте заявку
          ещё раз.
        </p>
      </FormResult>
    );
  }

  return (
    <form
      ref={formRef}
      // Пока скрипты не загрузились, браузер отправляет форму сам: ответит обработчик.
      action="/api/requests"
      method="post"
      onSubmit={handleSubmit}
      noValidate
      aria-label="Заявка на мастера"
      className="flex flex-col gap-4"
    >
      <Textarea
        label="Что нужно"
        required
        name="description"
        rows={3}
        maxLength={MAX_REQUEST_DESCRIPTION - addNote("", note).length}
        value={description}
        onChange={(event) => {
          setDescription(event.target.value);
          setErrors((prev) => ({ ...prev, description: undefined, category_slug: undefined }));
        }}
        error={errors.description}
        placeholder="Своими словами: что, где и когда удобно"
      />
      {note && <input type="hidden" name="note" value={note} />}
      {categorySlug ? (
        <input type="hidden" name="category_slug" value={categorySlug} />
      ) : (
        <Select
          label="Услуга"
          required
          name="category_slug"
          value={category}
          onChange={(event) => {
            setPicked(event.target.value);
            setErrors((prev) => ({ ...prev, category_slug: undefined }));
          }}
          error={errors.category_slug}
          hint={guessed ? "Подобрали по описанию. Можно изменить." : undefined}
        >
          <option value="">Выберите услугу</option>
          {services.map((group) => (
            <optgroup key={group.label} label={group.label}>
              {group.options.map((option) => (
                <option key={option.slug} value={option.slug}>
                  {option.name}
                </option>
              ))}
            </optgroup>
          ))}
        </Select>
      )}
      {cities ? (
        <Select
          label="Город"
          required
          name="city_slug"
          value={citySlug}
          onChange={(event) => onCityChange?.(event.target.value)}
        >
          {cities.map((city) => (
            <option key={city.slug} value={city.slug}>
              {city.name}
            </option>
          ))}
        </Select>
      ) : (
        <input type="hidden" name="city_slug" value={citySlug} />
      )}
      <Input
        label="Телефон"
        required
        name="phone"
        type="tel"
        inputMode="tel"
        autoComplete="tel"
        value={phone}
        onChange={(event) => {
          setPhone(formatPhoneInput(event.target.value));
          setErrors((prev) => ({ ...prev, phone: undefined }));
        }}
        error={errors.phone}
        hint={PHONE_HINT}
      />
      {/* Honeypot: скрытое поле, которое заполняют только боты. */}
      <div className="hidden" aria-hidden="true">
        <label htmlFor="request_trap_field">Не заполняйте это поле</label>
        <input
          id="request_trap_field"
          name="trap_field"
          type="text"
          tabIndex={-1}
          autoComplete="off"
          value={trap}
          onChange={(event) => setTrap(event.target.value)}
        />
      </div>

      {/* Ошибка отправки не стирает форму: человек не должен печатать заново. */}
      {result && (
        <p role="alert" className="text-sm font-medium leading-relaxed text-red-700">
          {result.status === "not_launched"
            ? "Приём заявок ещё не открыт, заявка не сохранена."
            : `Заявка не отправлена. ${result.message ?? "Попробуйте ещё раз."}`}
          {telegramUrl && (
            <>
              {" "}
              <a href={telegramUrl} target="_blank" rel="noopener noreferrer" className="font-semibold underline">
                Написать в Telegram
              </a>
            </>
          )}
        </p>
      )}

      <Button type="submit" size="lg" disabled={submitting}>
        {submitting ? "Отправляем…" : "Отправить заявку"}
      </Button>
      <p className="text-sm text-muted">
        Бесплатно. Отправляя заявку, вы соглашаетесь с{" "}
        <Link href="/privacy" className="text-primary underline">
          политикой конфиденциальности
        </Link>
        .
      </p>
    </form>
  );
}
