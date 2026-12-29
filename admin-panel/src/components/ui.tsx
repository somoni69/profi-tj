import type { ReactNode } from "react";
import type { DeskList } from "@/lib/desk-list";

const tones = {
  neutral: "bg-slate-100 text-slate-700",
  primary: "bg-primary-light text-primary-dark",
  warning: "bg-accent-light text-amber-800",
  success: "bg-success-light text-success-text",
  danger: "bg-danger-light text-danger-text",
} as const;

export function Badge({
  children,
  tone = "neutral",
}: {
  children: ReactNode;
  tone?: keyof typeof tones;
}) {
  return (
    <span className={`inline-flex rounded-full px-2.5 py-1 text-xs font-semibold ${tones[tone]}`}>
      {children}
    </span>
  );
}

export function Button({
  children,
  onClick,
  tone = "primary",
  type = "button",
  disabled = false,
  ariaLabel,
}: {
  children: ReactNode;
  onClick?: () => void;
  tone?: "primary" | "ghost" | "danger";
  type?: "button" | "submit";
  disabled?: boolean;
  ariaLabel?: string;
}) {
  const look = {
    primary: "bg-primary text-white hover:bg-primary-dark",
    ghost: "border border-line bg-white text-navy hover:bg-primary-light hover:text-primary",
    danger: "border border-red-200 bg-white text-danger-text hover:bg-danger-light",
  }[tone];

  return (
    <button
      type={type}
      onClick={onClick}
      disabled={disabled}
      aria-label={ariaLabel}
      aria-busy={disabled || undefined}
      className={`pressable min-h-11 rounded-lg px-3 py-2 text-sm font-semibold transition-colors duration-150 ease-[cubic-bezier(0.23,1,0.32,1)] disabled:cursor-not-allowed disabled:opacity-60 md:min-h-0 md:py-1.5 ${look}`}
    >
      {children}
    </button>
  );
}

export function DeskState({
  status,
  onRetry,
  children,
}: {
  status: "loading" | "ready" | "error";
  onRetry?: () => void;
  children: ReactNode;
}) {
  if (status === "loading") {
    return (
      <p role="status" className="rounded-2xl bg-white px-4 py-8 text-center text-sm text-muted ring-1 ring-line">
        Загружаем данные…
      </p>
    );
  }
  if (status === "error") {
    return (
      <div role="alert" className="rounded-2xl bg-white px-4 py-8 text-center ring-1 ring-line">
        <p className="text-sm text-navy">Не удалось загрузить данные.</p>
        {onRetry ? (
          <div className="mt-3 flex justify-center">
            <Button tone="ghost" onClick={onRetry}>
              Повторить
            </Button>
          </div>
        ) : null}
      </div>
    );
  }
  return <>{children}</>;
}

export function TruncationNotice({ shown, total }: { shown: number; total?: number }) {
  if (total === undefined || total <= shown) return null;
  return (
    <p role="status" className="mb-4 rounded-lg bg-slate-50 px-4 py-3 text-sm text-muted ring-1 ring-line">
      Показаны {shown} из {total}.
    </p>
  );
}

export function SearchBox({
  value,
  onChange,
  label,
}: {
  value: string;
  onChange: (value: string) => void;
  label: string;
}) {
  return (
    <label className="mb-4 block text-sm font-medium text-navy">
      {label}
      <input
        value={value}
        onChange={(event) => onChange(event.target.value)}
        type="search"
        className="mt-1 w-full rounded-lg border border-line bg-white px-3 py-2.5 text-base text-navy transition-colors duration-150 focus:border-primary md:max-w-sm"
      />
    </label>
  );
}

type ListState = Pick<DeskList<unknown>, "query" | "page" | "loading" | "failed">;

/** Пустая таблица после сбоя — это не «ничего нет»: иначе открытую жалобу сочтут закрытой. */
export function emptyListText({ query, page, loading, failed }: ListState, none: string): string {
  if (loading) return query ? "Ищем…" : "Загружаем…";
  if (failed) return page > 1 ? "Строки не загрузились." : "Среди последних строк совпадений нет, остальные не проверены.";
  if (page > 1) return "На этой странице строк больше нет.";
  return query ? "Ничего не нашли. Измените запрос." : none;
}

export function ListStatus({ list }: { list: ListState & { retry: () => void } }) {
  if (list.loading) {
    return (
      <p role="status" className="mb-4 text-sm text-muted">
        {list.query ? "Ищем по всей базе…" : "Загружаем страницу…"}
      </p>
    );
  }
  if (!list.failed) return null;
  return (
    <div role="alert" className="mb-4 flex flex-wrap items-center gap-3 text-sm text-danger-text">
      <span>
        {list.page > 1
          ? `Не удалось загрузить страницу ${list.page}.`
          : "Поиск по всей базе не сработал. Показаны только совпадения среди последних строк."}
      </span>
      <Button tone="ghost" onClick={list.retry}>Повторить</Button>
    </div>
  );
}

/** Имя не уникально: по ссылке из жалобы отмечаем именно ту строку. */
export function LinkedMark({ list, id }: { list: Pick<DeskList<unknown>, "linkedId">; id: string }) {
  if (list.linkedId !== id) return null;
  return (
    <p className="mt-1">
      <Badge tone="primary">Из жалобы</Badge>
    </p>
  );
}

/** Номер набирается касанием: оператор звонит прямо с телефона. */
export function PhoneLink({ phone }: { phone: string }) {
  if (!phone) return <span className="text-muted">—</span>;
  return (
    <a href={`tel:${phone}`} className="font-semibold whitespace-nowrap text-primary hover:underline">
      {phone}
    </a>
  );
}

export function Pager({
  page,
  lastPage,
  loading,
  onPage,
}: {
  page: number;
  lastPage: number;
  loading: boolean;
  onPage: (page: number) => void;
}) {
  if (lastPage <= 1) return null;
  return (
    <div className="mt-4 flex flex-wrap items-center justify-between gap-3">
      <p className="text-sm text-muted">Стр. {page} из {lastPage}</p>
      <div className="flex gap-2">
        <Button tone="ghost" ariaLabel="Предыдущая страница" disabled={page <= 1 || loading} onClick={() => onPage(page - 1)}>
          Назад
        </Button>
        <Button tone="ghost" ariaLabel="Следующая страница" disabled={page >= lastPage || loading} onClick={() => onPage(page + 1)}>
          Вперёд
        </Button>
      </div>
    </div>
  );
}

export function PageHeader({ title, hint }: { title: string; hint: string }) {
  return (
    <header className="mb-6">
      <h1 className="text-xl font-semibold tracking-tight text-navy md:text-2xl">{title}</h1>
      <p className="mt-1 text-sm text-muted">{hint}</p>
    </header>
  );
}

export function Panel({ children }: { children: ReactNode }) {
  return <div className="rounded-2xl bg-white ring-1 ring-line md:overflow-x-auto">{children}</div>;
}

export function Table({
  children,
  caption,
  ariaLabel,
}: {
  children: ReactNode;
  caption?: string;
  ariaLabel?: string;
}) {
  return (
    <table
      aria-label={ariaLabel}
      className="data-table w-full border-collapse text-left text-sm md:min-w-[720px]"
    >
      {caption ? <caption className="sr-only">{caption}</caption> : null}
      {children}
    </table>
  );
}

export function Th({ children }: { children: ReactNode }) {
  return (
    <th className="border-b border-line bg-slate-50 px-4 py-3 text-xs font-medium tracking-wide text-muted uppercase">
      {children}
    </th>
  );
}

export function Td({ children, label, colSpan }: { children: ReactNode; label: string; colSpan?: number }) {
  return (
    <td data-label={label} colSpan={colSpan} className="border-b border-line px-4 py-3 align-middle text-navy md:border-b">
      <span className="min-w-0">{children}</span>
    </td>
  );
}
