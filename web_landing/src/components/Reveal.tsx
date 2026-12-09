"use client";

import { useEffect, useRef, useState, type ReactNode } from "react";

type RevealState = "idle" | "hidden" | "shown";

/**
 * Появление блока при скролле через IntersectionObserver.
 * SSR рендерит содержимое видимым (idle): без JS контент доступен.
 * Скрывает только блоки ниже вьюпорта, проявляет при попадании в кадр.
 * Уважает prefers-reduced-motion.
 */
export default function Reveal({
  children,
  className = "",
  delay = 0,
}: {
  children: ReactNode;
  className?: string;
  delay?: number;
}) {
  const ref = useRef<HTMLDivElement>(null);
  const [state, setState] = useState<RevealState>("idle");

  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      setState("shown");
      return;
    }
    // Без IntersectionObserver блок просто остаётся видимым: прогрессивное
    // улучшение, а не падение страницы.
    if (typeof IntersectionObserver === "undefined") {
      setState("shown");
      return;
    }
    const io = new IntersectionObserver(
      ([entry]) => {
        if (entry.isIntersecting) {
          setState("shown");
          io.disconnect();
        } else {
          setState("hidden");
        }
      },
      { threshold: 0.1, rootMargin: "0px 0px -60px 0px" },
    );
    io.observe(el);
    return () => io.disconnect();
  }, []);

  const stateClass = state === "hidden" ? "reveal-hidden" : state === "shown" ? "reveal-shown" : "";

  return (
    <div
      ref={ref}
      className={`reveal ${stateClass} ${className}`}
      style={delay ? { transitionDelay: `${delay}ms` } : undefined}
    >
      {children}
    </div>
  );
}