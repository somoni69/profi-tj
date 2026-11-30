import type { ReactNode } from "react";

const tones = {
  neutral: "bg-slate-100 text-slate-700",
  primary: "bg-primary-light text-primary-dark",
  warning: "bg-accent-light text-amber-800",
  success: "bg-success-light text-success",
  danger: "bg-danger-light text-danger",
} as const;

export function Badge({
  children,
  tone = "neutral",
}: {
  children: ReactNode;
  tone?: keyof typeof tones;
}) {
  return (
    <span className={`inline-flex rounded-full px-2.5 py-0.5 text-xs font-medium ${tones[tone]}`}>
      {children}
    </span>
  );
}

export function Button({
  children,
  onClick,
  tone = "primary",
  type = "button",
}: {
  children: ReactNode;
  onClick?: () => void;
  tone?: "primary" | "ghost" | "danger";
  type?: "button" | "submit";
}) {
  const look = {
    primary: "bg-primary text-white hover:bg-primary-dark",
    ghost: "bg-white text-navy ring-1 ring-line hover:bg-slate-50",
    danger: "bg-white text-danger ring-1 ring-red-200 hover:bg-danger-light",
  }[tone];

  return (
    <button
      type={type}
      onClick={onClick}
      className={`rounded-lg px-3 py-1.5 text-sm font-medium ${look}`}
    >
      {children}
    </button>
  );
}

export function PageHeader({ title, hint }: { title: string; hint: string }) {
  return (
    <header className="mb-6">
      <h1 className="text-2xl font-semibold tracking-tight text-navy">{title}</h1>
      <p className="mt-1 text-sm text-muted">{hint}</p>
    </header>
  );
}

export function Panel({ children }: { children: ReactNode }) {
  return <div className="overflow-x-auto rounded-2xl bg-white ring-1 ring-line">{children}</div>;
}

export function Table({ children }: { children: ReactNode }) {
  return <table className="w-full min-w-[720px] border-collapse text-left text-sm">{children}</table>;
}

export function Th({ children }: { children: ReactNode }) {
  return (
    <th className="border-b border-line bg-slate-50 px-4 py-3 text-xs font-medium tracking-wide text-muted uppercase">
      {children}
    </th>
  );
}

export function Td({ children }: { children: ReactNode }) {
  return <td className="border-b border-line px-4 py-3 align-middle text-navy">{children}</td>;
}
