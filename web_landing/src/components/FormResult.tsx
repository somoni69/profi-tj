import type { ReactNode } from "react";

/** Форма выше экрана телефона: без этого после отправки виден не ответ, а то, что под ней. */
function reveal(node: HTMLDivElement | null) {
  node?.focus({ preventScroll: true });
  node?.scrollIntoView?.({ block: "center" });
}

/** Ответ, который встаёт на место формы: сам попадает на экран и в скринридер. */
export default function FormResult({
  role = "status",
  className = "",
  children,
}: {
  role?: "status" | "alert";
  className?: string;
  children: ReactNode;
}) {
  return (
    <div ref={reveal} tabIndex={-1} role={role} className={`outline-none ${className}`}>
      {children}
    </div>
  );
}
