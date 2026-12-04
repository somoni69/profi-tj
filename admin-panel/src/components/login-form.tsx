"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { DEMO_ADMIN, matchDemoAdmin } from "@/lib/demo";
import { readSession, writeSession } from "@/lib/session";

export function LoginForm() {
  const router = useRouter();
  const [phone, setPhone] = useState<string>(DEMO_ADMIN.phone);
  const [code, setCode] = useState("");
  const [error, setError] = useState("");

  useEffect(() => {
    if (readSession()) router.replace("/");
  }, [router]);

  function submit(event: React.FormEvent) {
    event.preventDefault();
    if (!matchDemoAdmin(phone, code)) {
      // Код и номер демо-доступа НЕ показываем в UI: панель — прототип,
      // её нельзя публиковать (см. admin-panel/README.md).
      setError("Неверный номер или код.");
      return;
    }
    writeSession({ name: DEMO_ADMIN.name, phone: DEMO_ADMIN.phone });
    router.replace("/");
  }

  return (
    <form onSubmit={submit} className="space-y-4">
      <label className="block text-sm font-medium text-navy">
        Телефон
        <input
          name="phone"
          value={phone}
          onChange={(event) => setPhone(event.target.value)}
          autoComplete="tel"
          className="mt-1 w-full rounded-lg border border-line px-3 py-2.5 text-base transition-colors duration-150 focus:border-primary"
        />
      </label>
      <label className="block text-sm font-medium text-navy">
        Код из 4 цифр
        <input
          name="code"
          value={code}
          onChange={(event) => setCode(event.target.value)}
          inputMode="numeric"
          autoComplete="one-time-code"
          className="mt-1 w-full rounded-lg border border-line px-3 py-2.5 text-base tracking-[0.3em] transition-colors duration-150 focus:border-primary"
        />
      </label>
      {error ? (
        <p role="alert" className="text-sm text-danger">
          {error}
        </p>
      ) : null}
      <button
        type="submit"
        className="pressable w-full rounded-lg bg-primary px-4 py-2.5 font-semibold text-white transition-colors duration-150 ease-[cubic-bezier(0.23,1,0.32,1)] hover:bg-primary-dark"
      >
        Войти
      </button>
    </form>
  );
}
