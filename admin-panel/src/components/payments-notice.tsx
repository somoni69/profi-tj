"use client";

import { useEffect, useState } from "react";
import { useAdminRole, useDeskFreshness } from "@/lib/store";

/** Предупреждаем только при точном «выключено»: сбой запроса тревогой не считается. */
export function PaymentsNotice() {
  const isAdmin = useAdminRole() === "admin";
  // Вместе со столом: после настройки Railway плашка уйдёт по кнопке «Обновить».
  const { loadedAt } = useDeskFreshness();
  const [off, setOff] = useState(false);

  useEffect(() => {
    if (!isAdmin) return;
    let cancelled = false;
    void fetch("/api/payments", { headers: { Accept: "application/json" }, cache: "no-store" })
      .then(async (response) => {
        const payload = response.ok
          ? ((await response.json()) as { data?: { paymentsEnabled?: unknown } })
          : null;
        return payload?.data?.paymentsEnabled === false;
      })
      .catch(() => false)
      .then((next) => {
        if (!cancelled) setOff(next);
      });
    return () => {
      cancelled = true;
    };
  }, [isAdmin, loadedAt]);

  if (!isAdmin || !off) return null;
  return (
    <div role="status" className="mb-6 rounded-lg bg-accent-light px-4 py-3 text-sm text-amber-800 ring-1 ring-amber-200">
      <p className="font-semibold">
        Оплата выключена: на Railway в api-core не задана <span className="break-all">PAYMENT_DETAILS</span>
      </p>
      <p className="mt-1">Купить чат или пакет откликов сейчас нельзя. Заявки компаний принимаются.</p>
    </div>
  );
}
