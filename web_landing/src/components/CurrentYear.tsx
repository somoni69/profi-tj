"use client";

import { useEffect, useState } from "react";

/**
 * Текущий год в футере.
 *
 * Год, посчитанный на сервере, попадает в статическую разметку навсегда
 * (аудит W-L5): после 1 января страница продолжает показывать старый год.
 * Рендерим год только на клиенте — тогда он всегда актуален и при этом
 * нет расхождения разметки сервера и клиента (на сервере вывод пустой).
 */
export default function CurrentYear() {
  const [year, setYear] = useState<number | null>(null);

  useEffect(() => {
    setYear(new Date().getFullYear());
  }, []);

  return <>{year ?? ""}</>;
}
