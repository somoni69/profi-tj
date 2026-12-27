"use client";

import { useState } from "react";
import Link from "next/link";
import Button from "@/components/ui/Button";
import Input, { Select, Textarea } from "@/components/ui/Input";
import { CITIES, ROOT_CATEGORIES } from "@/lib/catalog";
import { getTelegramUrl } from "@/lib/config";
import { getDictionary } from "@/lib/i18n";
import type { LeadSubmitResult } from "@/lib/types";
import {
  formatPhoneInput,
  toMasterLead,
  validateMasterLead,
  type MasterLeadErrors,
  type MasterLeadInput,
} from "@/lib/validation";

const EMPTY: MasterLeadInput = {
  name: "",
  phone: "+992 ",
  city_slug: "",
  category_slug: "",
  experience_years: "",
  comment: "",
};

type FormState =
  | { kind: "editing" }
  | { kind: "submitting" }
  | { kind: "done"; result: LeadSubmitResult };

export default function MasterLeadForm() {
  const t = getDictionary();
  const [values, setValues] = useState<MasterLeadInput>(EMPTY);
  const [errors, setErrors] = useState<MasterLeadErrors>({});
  const [state, setState] = useState<FormState>({ kind: "editing" });
  // Honeypot: скрытое поле, которое заполняют только боты.
  const [trap, setTrap] = useState("");
  const telegramUrl = getTelegramUrl();

  function set<K extends keyof MasterLeadInput>(key: K, value: string) {
    setValues((prev) => ({ ...prev, [key]: value }));
    setErrors((prev) => ({ ...prev, [key]: undefined }));
  }

  async function handleSubmit(event: React.FormEvent) {
    event.preventDefault();
    const validationErrors = validateMasterLead(values);
    setErrors(validationErrors);
    const firstInvalid = Object.keys(validationErrors)[0];
    if (firstInvalid) {
      // Фокус на первое поле с ошибкой: на телефоне оно может быть за экраном.
      const form = event.currentTarget as HTMLFormElement;
      form.querySelector<HTMLElement>(`[name="${firstInvalid}"]`)?.focus();
      return;
    }

    const lead = toMasterLead(values)!;
    setState({ kind: "submitting" });
    try {
      const response = await fetch("/api/leads", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ ...lead, trap_field: trap }),
      });
      const result = (await response.json()) as LeadSubmitResult;
      setState({ kind: "done", result });
    } catch {
      setState({
        kind: "done",
        result: { status: "error", message: "Не удалось отправить заявку. Попробуйте ещё раз." },
      });
    }
  }

  if (state.kind === "done") {
    const { result } = state;
    if (result.status === "submitted") {
      return (
        <div role="status" className="rounded-xl border border-green-200 bg-success-light p-6">
          <h3 className="text-lg font-semibold text-success-text">Заявка отправлена!</h3>
          <p className="mt-2 text-sm text-navy">
            Спасибо, {values.name.trim()}! Мы свяжемся с вами по номеру {values.phone.trim()} при
            запуске сервиса.
          </p>
        </div>
      );
    }
    if (result.status === "not_launched") {
      return (
        <div role="status" className="rounded-xl border border-amber-200 bg-accent-light p-6">
          <h3 className="text-lg font-semibold text-accent-text">
            {telegramUrl ? t.demo.notLaunched : "Сервис ещё не запущен"}
          </h3>
          <p className="mt-2 text-sm text-navy">
            Заявка не была сохранена на сервере: сервис ещё в разработке.{" "}
            {telegramUrl ? (
              <>
                Напишите нам в Telegram, чтобы попасть в список первых мастеров:{" "}
                <a
                  href={telegramUrl}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="font-semibold text-primary underline"
                >
                  наш Telegram
                </a>
                .
              </>
            ) : (
              <>Мы скоро откроемся. Следите за обновлениями.</>
            )}
          </p>
          <div className="mt-4">
            <Button variant="outline" onClick={() => setState({ kind: "editing" })}>
              Вернуться к форме
            </Button>
          </div>
        </div>
      );
    }
    return (
      <div role="alert" className="rounded-xl border border-red-200 bg-red-50 p-6">
        <h3 className="text-lg font-semibold text-red-700">Не получилось отправить заявку</h3>
        <p className="mt-2 text-sm text-navy">
          {result.message ?? "Сервер недоступен."} Попробуйте ещё раз чуть позже.
        </p>
        <div className="mt-4">
          <Button variant="outline" onClick={() => setState({ kind: "editing" })}>
            Попробовать ещё раз
          </Button>
        </div>
      </div>
    );
  }

  const submitting = state.kind === "submitting";

  return (
    <form method="post" onSubmit={handleSubmit} noValidate className="flex flex-col gap-4" aria-label="Анкета мастера">
      <Input
        label="Ваше имя"
        required
        name="name"
        value={values.name}
        onChange={(event) => set("name", event.target.value)}
        error={errors.name}
        placeholder="Например, Далер"
        autoComplete="name"
        maxLength={120}
      />
      <Input
        label="Телефон"
        required
        type="tel"
        inputMode="tel"
        name="phone"
        value={values.phone}
        onChange={(event) => set("phone", formatPhoneInput(event.target.value))}
        error={errors.phone}
        hint="Формат: +992 XX XXX XX XX"
        placeholder="+992 90 123 45 67"
        autoComplete="tel"
      />
      <Select
        label="Город"
        required
        name="city_slug"
        value={values.city_slug}
        onChange={(event) => set("city_slug", event.target.value)}
        error={errors.city_slug}
      >
        <option value="">Выберите город</option>
        {CITIES.map((city) => (
          <option key={city.slug} value={city.slug}>
            {city.name.ru}
          </option>
        ))}
      </Select>
      <Select
        label="Категория услуг"
        required
        name="category_slug"
        value={values.category_slug}
        onChange={(event) => set("category_slug", event.target.value)}
        error={errors.category_slug}
      >
        <option value="">Выберите категорию</option>
        {ROOT_CATEGORIES.map((root) => (
          <optgroup key={root.slug} label={root.name.ru}>
            {root.children.map((child) => (
              <option key={child.slug} value={child.slug}>
                {child.name.ru}
              </option>
            ))}
          </optgroup>
        ))}
      </Select>
      <Input
        label="Опыт (лет, необязательно)"
        type="number"
        inputMode="numeric"
        min={0}
        max={60}
        name="experience_years"
        value={values.experience_years}
        onChange={(event) => set("experience_years", event.target.value)}
        error={errors.experience_years}
        placeholder="Например, 5"
      />
      <Textarea
        label="Комментарий"
        name="comment"
        value={values.comment}
        onChange={(event) => set("comment", event.target.value)}
        error={errors.comment}
        hint="Необязательно: расскажите о себе, инструментах, районах выезда (до 500 символов)"
        maxLength={500}
        rows={4}
      />
      {/* Honeypot: скрытое поле, которое заполняют только боты. */}
      <div className="hidden" aria-hidden="true">
        <label htmlFor="lead_trap_field">Не заполняйте это поле</label>
        <input
          id="lead_trap_field"
          name="trap_field"
          type="text"
          tabIndex={-1}
          autoComplete="off"
          value={trap}
          onChange={(event) => setTrap(event.target.value)}
        />
      </div>

      <Button type="submit" size="lg" disabled={submitting}>
        {submitting ? t.common.sending : "Отправить анкету"}
      </Button>
      <p className="text-xs text-muted">
        Отправляя анкету, вы соглашаетесь с{" "}
        <Link href="/privacy" className="text-primary underline">
          политикой конфиденциальности
        </Link>
        . Телефон нужен только для связи при запуске сервиса.
      </p>
    </form>
  );
}