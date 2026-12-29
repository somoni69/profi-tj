"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";

const FIELD =
  "mt-1 w-full rounded-lg border border-line px-3 py-2.5 text-base transition-colors duration-150 focus:border-primary";

export function LoginForm() {
  const router = useRouter();
  const [login, setLogin] = useState("");
  const [password, setPassword] = useState("");
  const [visible, setVisible] = useState(false);
  const [error, setError] = useState("");
  const [pending, setPending] = useState(false);

  useEffect(() => {
    let cancelled = false;
    void fetch("/api/session", { headers: { Accept: "application/json" } }).then((response) => {
      if (!cancelled && response.ok) router.replace("/");
    }).catch(() => {
      // Нет сети: форма остаётся, об ошибке скажет сам вход.
    });
    return () => {
      cancelled = true;
    };
  }, [router]);

  async function submit(event: React.FormEvent) {
    event.preventDefault();
    if (!login.trim() || !password) {
      setError("Введите логин и пароль.");
      return;
    }
    setError("");
    setPending(true);
    try {
      const response = await fetch("/api/session/login", {
        method: "POST",
        headers: { Accept: "application/json", "Content-Type": "application/json" },
        body: JSON.stringify({ login: login.trim(), password }),
      });
      if (!response.ok) {
        const payload = (await response.json().catch(() => null)) as { message?: string } | null;
        setError(payload?.message || "Не удалось войти.");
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
        Логин
        <input
          name="username"
          value={login}
          onChange={(event) => setLogin(event.target.value)}
          autoComplete="username"
          autoCapitalize="none"
          spellCheck={false}
          className={FIELD}
        />
      </label>
      <label className="block text-sm font-medium text-navy">
        Пароль
        <input
          name="password"
          type={visible ? "text" : "password"}
          value={password}
          onChange={(event) => setPassword(event.target.value)}
          autoComplete="current-password"
          className={FIELD}
        />
      </label>
      <label className="flex items-center gap-2 text-sm text-muted">
        <input type="checkbox" checked={visible} onChange={(event) => setVisible(event.target.checked)} />
        Показать пароль
      </label>
      {error ? (
        <p role="alert" className="text-sm text-danger-text">
          {error}
        </p>
      ) : null}
      <button
        type="submit"
        disabled={pending}
        className="pressable w-full rounded-lg bg-primary px-4 py-2.5 font-semibold text-white transition-colors duration-150 ease-[cubic-bezier(0.23,1,0.32,1)] hover:bg-primary-dark disabled:opacity-60"
      >
        Войти
      </button>
    </form>
  );
}
