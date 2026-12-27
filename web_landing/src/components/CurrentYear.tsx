"use client";

import { useSyncExternalStore } from "react";

/**
 * Текущий год в футере.
 *
 * Год, посчитанный на сервере, попадает в статическую разметку навсегда
 * (аудит W-L5): после 1 января страница продолжает показывать старый год.
 * Рендерим год только на клиенте — тогда он всегда актуален и при этом нет
 * расхождения разметки сервера и клиента (на сервере вывод пустой).
 *
 * `useSyncExternalStore` умеет ровно это: серверный снимок (пусто) на SSR и при
 * гидратации, клиентский — после. Без эффекта и без setState в теле эффекта,
 * на который ругается правило react-hooks/set-state-in-effect из
 * eslint-config-next 16.
 */
function subscribeToNothing(): () => void {
  return () => {};
}

/** Сайт выходит под 2027 год: раньше него не показываем, дальше год идёт сам. */
const FIRST_YEAR = 2027;

export default function CurrentYear() {
  const year = useSyncExternalStore(
    subscribeToNothing,
    () => String(Math.max(FIRST_YEAR, new Date().getFullYear())),
    () => "",
  );

  return <>{year}</>;
}
