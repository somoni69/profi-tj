"use client";

import { useState } from "react";
import Link from "next/link";
import Button from "@/components/ui/Button";
import Input, { Select, Textarea } from "@/components/ui/Input";
import { isUuid } from "@/lib/config";
import {
  MAX_REPORT_COMMENT_LENGTH,
  REPORTABLE_TYPE_LABELS,
  REPORTABLE_TYPES,
  REPORT_REASON_LABELS,
  REPORT_REASONS,
  type ReportableType,
  type ReportReason,
} from "@/lib/report";

interface ReportFormProps {
  /** Что жалоба (по умолчанию — анкета мастера). */
  initialType?: ReportableType;
  /** Идентификатор объекта жалобы (UUID) — из ссылки «Пожаловаться». */
  initialId?: string;
}

type FormState =
  | { kind: "editing" }
  | { kind: "submitting" }
  | { kind: "done"; ok: boolean; message?: string };

/**
 * Форма жалобы для гостя: без авторизации и без телефона.
 * Отправка идёт через /api/report (route handler проксирует на бэкенд).
 */
export default function ReportForm({ initialType = "user", initialId = "" }: ReportFormProps) {
  const [type, setType] = useState<ReportableType>(initialType);
  const [reportableId, setReportableId] = useState(initialId);
  const [reason, setReason] = useState<ReportReason>("spam");
  const [comment, setComment] = useState("");
  const [trap, setTrap] = useState("");
  const [errors, setErrors] = useState<{ id?: string; comment?: string }>({});
  const [state, setState] = useState<FormState>({ kind: "editing" });

  async function handleSubmit(event: React.FormEvent) {
    event.preventDefault();

    const nextErrors: { id?: string; comment?: string } = {};
    const trimmedId = reportableId.trim();
    if (!trimmedId) {
      nextErrors.id = "Укажите объект жалобы";
    } else if (!isUuid(trimmedId)) {
      nextErrors.id = "Идентификатор должен быть UUID (например, из ссылки «Пожаловаться»).";
    }
    if (comment.length > MAX_REPORT_COMMENT_LENGTH) {
      nextErrors.comment = `Комментарий слишком длинный (максимум ${MAX_REPORT_COMMENT_LENGTH} символов)`;
    }
    setErrors(nextErrors);
    const firstInvalid = Object.keys(nextErrors)[0];
    if (firstInvalid) {
      const form = event.currentTarget as HTMLFormElement;
      form.querySelector<HTMLElement>(`[name="${firstInvalid}"]`)?.focus();
      return;
    }

    setState({ kind: "submitting" });
    try {
      const response = await fetch("/api/report", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          reportable_type: type,
          reportable_id: trimmedId,
          reason,
          comment: comment.trim() || undefined,
          trap_field: trap,
        }),
      });
      const result = (await response.json().catch(() => null)) as {
        status?: string;
        message?: string;
      } | null;

      if (response.ok && result?.status === "submitted") {
        setState({ kind: "done", ok: true });
        return;
      }
      setState({
        kind: "done",
        ok: false,
        message:
          result?.message ?? "Не удалось отправить жалобу. Попробуйте позже или напишите нам.",
      });
    } catch {
      setState({
        kind: "done",
        ok: false,
        message: "Не удалось связаться с сервером. Попробуйте ещё раз чуть позже.",
      });
    }
  }

  if (state.kind === "done") {
    if (state.ok) {
      return (
        <div role="status" className="rounded-xl border border-green-200 bg-success-light p-6">
          <h2 className="text-lg font-semibold text-success-text">Жалоба отправлена</h2>
          <p className="mt-2 text-sm text-navy">
            Спасибо! Администрация рассмотрит жалобу и при необходимости приостановит показ
            анкеты. Обычно это занимает до одного рабочего дня.
          </p>
        </div>
      );
    }
    return (
      <div role="alert" className="rounded-xl border border-red-200 bg-red-50 p-6">
        <h2 className="text-lg font-semibold text-red-700">Жалоба не отправлена</h2>
        <p className="mt-2 text-sm text-navy">
          {state.message ?? "Сервис жалоб временно недоступен."}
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
    <form method="post" onSubmit={handleSubmit} noValidate className="flex flex-col gap-4" aria-label="Форма жалобы">
      <Select
        label="Что жалоба"
        required
        value={type}
        onChange={(event) => setType(event.target.value as ReportableType)}
      >
        {REPORTABLE_TYPES.map((value) => (
          <option key={value} value={value}>
            {REPORTABLE_TYPE_LABELS[value]}
          </option>
        ))}
      </Select>

      <Input
        label="Идентификатор объекта"
        required
        name="id"
        value={reportableId}
        onChange={(event) => setReportableId(event.target.value)}
        error={errors.id}
        hint="UUID из ссылки «Пожаловаться» на странице анкеты"
        placeholder="00000000-0000-7000-8000-000000000000"
        spellCheck={false}
        autoComplete="off"
      />

      <Select
        label="Причина"
        required
        value={reason}
        onChange={(event) => setReason(event.target.value as ReportReason)}
      >
        {REPORT_REASONS.map((value) => (
          <option key={value} value={value}>
            {REPORT_REASON_LABELS[value]}
          </option>
        ))}
      </Select>

      <Textarea
        label="Комментарий"
        name="comment"
        value={comment}
        onChange={(event) => setComment(event.target.value)}
        error={errors.comment}
        hint={`Необязательно: что именно не так (до ${MAX_REPORT_COMMENT_LENGTH} символов)`}
        maxLength={MAX_REPORT_COMMENT_LENGTH}
        rows={5}
      />

      {/* Honeypot: скрытое поле, которое заполняют только боты. */}
      <div className="hidden" aria-hidden="true">
        <label htmlFor="trap_field">Не заполняйте это поле</label>
        <input
          id="trap_field"
          name="trap_field"
          type="text"
          tabIndex={-1}
          autoComplete="off"
          value={trap}
          onChange={(event) => setTrap(event.target.value)}
        />
      </div>

      <Button type="submit" size="lg" disabled={submitting}>
        {submitting ? "Отправляем…" : "Отправить жалобу"}
      </Button>
      <p className="text-xs text-muted">
        Жалоба отправляется без регистрации и без номера телефона. Логин не нужен — жалобу
        рассматривает администрация. Подробнее — в{" "}
        <Link href="/privacy" className="text-primary underline">
          политике конфиденциальности
        </Link>
        .
      </p>
    </form>
  );
}
