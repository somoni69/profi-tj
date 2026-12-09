import { getDictionary } from "@/lib/i18n";

interface BadgeProps {
  variant?: "verified" | "pending" | "demo";
  children?: React.ReactNode;
}

/** Бейдж доверия: «Паспорт проверен» (success), на проверке, demo-пометка. */
export default function Badge({ variant = "verified", children }: BadgeProps) {
  const t = getDictionary();
  if (variant === "verified") {
    return (
      <span className="inline-flex items-center gap-1 rounded-full bg-success-light px-2.5 py-1 text-xs font-semibold text-success-text">
        <svg aria-hidden="true" viewBox="0 0 20 20" fill="currentColor" className="h-3.5 w-3.5">
          <path
            fillRule="evenodd"
            d="M10 18a8 8 0 100-16 8 8 0 000 16zm3.857-9.809a.75.75 0 00-1.214-.882l-3.483 4.79-1.88-1.88a.75.75 0 10-1.06 1.061l2.5 2.5a.75.75 0 001.137-.089l4-5.5z"
            clipRule="evenodd"
          />
        </svg>
        {children ?? t.badge.passportVerified}
      </span>
    );
  }
  if (variant === "pending") {
    return (
      <span className="inline-flex items-center gap-1 rounded-full bg-slate-100 px-2.5 py-1 text-xs font-medium text-muted">
        Паспорт на проверке
      </span>
    );
  }
  return (
    <span className="inline-flex items-center gap-1 rounded-full bg-accent-light px-2.5 py-1 text-xs font-semibold text-accent-text">
      {children ?? "Пример анкеты"}
    </span>
  );
}