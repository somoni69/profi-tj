import { useEffectEvent, useLayoutEffect, useRef } from "react";

/**
 * На медленном интернете форма видна раньше, чем загрузятся скрипты, и человек
 * успевает её заполнить. React начинает с пустого состояния и при первой же
 * перерисовке стирает введённое. Забираем значения из полей сразу после загрузки.
 *
 * Именно layout-эффект: обычный сработал бы позже перерисовки с сохранённым городом.
 */
export function useTypedBeforeLoad(restore: (value: (name: string) => string) => void) {
  const formRef = useRef<HTMLFormElement>(null);
  const onLoad = useEffectEvent(restore);

  useLayoutEffect(() => {
    if (!formRef.current) return;
    const data = new FormData(formRef.current);
    onLoad((name) => String(data.get(name) ?? ""));
  }, []);

  return formRef;
}
