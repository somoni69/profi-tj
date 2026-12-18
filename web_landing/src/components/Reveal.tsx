"use client";

import { useEffect, useRef, useState, useSyncExternalStore, type ReactNode } from "react";

type RevealState = "idle" | "hidden" | "shown";

/**
 * Подписка не нужна: значение меняется не чаще раза в год (CurrentYear) или
 * один раз при монтировании (Reveal). useSyncExternalStore требует функцию
 * подписки, но с пустой подпиской тоже работает — он нужен ради снимков
 * «сервер / клиент», а не ради обновлений.
 */
function subscribeToNothing(): () => void {
  return () => {};
}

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
  const [observed, setObserved] = useState<RevealState>("idle");

  // Браузерные условия читаем через useSyncExternalStore: серверный снимок
  // (false) на SSR и при гидратации, клиентский — после. Так блок сразу
  // показывается без setState в теле эффекта, на который ругается правило
  // react-hooks/set-state-in-effect из eslint-config-next 16.
  const reducedMotion = useSyncExternalStore(
    subscribeToNothing,
    () => window.matchMedia("(prefers-reduced-motion: reduce)").matches,
    () => false,
  );
  const noObserver = useSyncExternalStore(
    subscribeToNothing,
    () => typeof IntersectionObserver === "undefined",
    () => false,
  );

  const showImmediately = reducedMotion || noObserver;
  const state: RevealState = showImmediately ? "shown" : observed;

  useEffect(() => {
    const el = ref.current;
    // Без IntersectionObserver блок просто остаётся видимым: прогрессивное
    // улучшение, а не падение страницы.
    if (!el || showImmediately) return;

    const io = new IntersectionObserver(
      ([entry]) => {
        if (entry.isIntersecting) {
          setObserved("shown");
          io.disconnect();
        } else {
          setObserved("hidden");
        }
      },
      { threshold: 0.1, rootMargin: "0px 0px -60px 0px" },
    );
    io.observe(el);
    return () => io.disconnect();
  }, [showImmediately]);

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
