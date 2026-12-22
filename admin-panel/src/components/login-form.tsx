"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";

export function LoginForm() {
  const router = useRouter();
  const [phone, setPhone] = useState("");
  const [code, setCode] = useState("");
  const [error, setError] = useState("");
  const [sent, setSent] = useState(false);
  const [pending, setPending] = useState(false);

  useEffect(() => {
    let cancelled = false;
    void fetch("/api/session", { headers: { Accept: "application/json" } }).then((response) => {
      if (!cancelled && response.ok) router.replace("/");
    });
    return () => {
      cancelled = true;
    };
  }, [router]);

  async function requestCode() {
    setError("");
    setPending(true);
    try {
      const response = await fetch("/api/session/otp", {
        method: "POST",
        headers: { Accept: "application/json", "Content-Type": "application/json" },
        body: JSON.stringify({ phone }),
      });
      if (!response.ok) {
        const payload = (await response.json().catch(() => null)) as { message?: string } | null;
        setError(payload?.message || "Не удалось отправить код.");
        return;
      }
      setSent(true);
    } catch {
      setError("Нет связи с сервером. Проверьте сеть и попробуйте ещё раз.");
    } finally {
      setPending(false);
    }
  }

  async function submit(event: React.FormEvent) {
    event.preventDefault();
    // Enter в поле телефона: кода ещё нет, значит человек хочет его получить.
    if (!code.trim()) {
      await requestCode();
      return;
    }
    setError("");
    setPending(true);
    try {
      const response = await fetch("/api/session/verify", {
        method: "POST",
        headers: { Accept: "application/json", "Content-Type": "application/json" },
        body: JSON.stringify({ phone, code }),
      });
      if (!response.ok) {
        const payload = (await response.json().catch(() => null)) as { message?: string } | null;
        setError(payload?.message || "Неверный номер или код.");
        return;
      }
      router.replace("/");
    } catch {
      setError("Нет связи с сервером. Проверьте сеть и попробуйте ещё раз.");
    } finally {
      setPending(false);
    }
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
          placeholder="+992"
          className="mt-1 w-full rounded-lg border border-line px-3 py-2.5 text-base transition-colors duration-150 focus:border-primary"
        />
      </label>
      <button
        type="button"
        disabled={pending}
        onClick={() => void requestCode()}
        className="pressable w-full rounded-lg border border-line px-4 py-2.5 font-semibold text-navy transition-colors duration-150 hover:border-primary"
      >
        Получить код
      </button>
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
      {sent && !error ? <p className="text-sm text-muted">Код отправлен. Введите его и войдите.</p> : null}
      {error ? (
        <p role="alert" className="text-sm text-danger-text">
          {error}
        </p>
      ) : null}
      <button
        type="submit"
        disabled={pending}
        className="pressable w-full rounded-lg bg-primary px-4 py-2.5 font-semibold text-white transition-colors duration-150 ease-[cubic-bezier(0.23,1,0.32,1)] hover:bg-primary-dark"
      >
        Войти
      </button>
    </form>
  );
}
