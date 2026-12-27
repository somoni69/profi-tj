"use client";

import { useState } from "react";
import { Button } from "./ui";

interface Photos {
  front: string | null;
  selfie: string | null;
}

type State = { status: "idle" | "loading" } | { status: "error"; message: string } | { status: "ready"; photos: Photos };

function Photo({ url, label, onLoad }: { url: string | null; label: string; onLoad: () => void }) {
  const [broken, setBroken] = useState(false);
  if (!url || broken) {
    return <p className="rounded-lg bg-slate-50 px-3 py-4 text-sm text-muted">{label}: фото недоступно.</p>;
  }
  return (
    <a href={url} target="_blank" rel="noopener noreferrer" className="block">
      <span className="mb-1 block text-xs text-muted">{label}</span>
      {/* Подписанная ссылка живёт 5 минут: оптимизатор Next сохранил бы копию паспорта в кэше. */}
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src={url}
        alt={label}
        referrerPolicy="no-referrer"
        onLoad={onLoad}
        onError={() => setBroken(true)}
        className="max-h-64 max-w-full rounded-lg border border-line"
      />
    </a>
  );
}

/** Фото грузим только по нажатию: ссылки на паспорт не должны висеть у каждой строки. */
export function PassportPhotos({ id, name, onSeen }: { id: string; name: string; onSeen?: () => void }) {
  const [state, setState] = useState<State>({ status: "idle" });
  const [seen, setSeen] = useState<ReadonlySet<string>>(new Set());

  async function load() {
    setState({ status: "loading" });
    try {
      const response = await fetch(`/api/desk/verifications/${id}/photos`, {
        headers: { Accept: "application/json" },
        cache: "no-store",
      });
      if (response.status === 401) {
        window.location.replace("/login");
        return;
      }
      const payload = (await response.json().catch(() => null)) as { data?: Photos; message?: string } | null;
      if (!response.ok || !payload?.data) {
        setState({ status: "error", message: payload?.message || "Не удалось получить фото." });
        return;
      }
      setState({ status: "ready", photos: payload.data });
    } catch {
      setState({ status: "error", message: "Сервер админки недоступен." });
    }
  }

  function markSeen(key: string) {
    const next = new Set(seen).add(key);
    setSeen(next);
    if (next.size === 2) onSeen?.();
  }

  return (
    <div className="flex flex-col items-start gap-2">
      {state.status === "ready" ? (
        <div className="flex flex-wrap gap-3">
          <Photo key={state.photos.front} url={state.photos.front} label="Паспорт" onLoad={() => markSeen("front")} />
          <Photo key={state.photos.selfie} url={state.photos.selfie} label="Селфи с паспортом" onLoad={() => markSeen("selfie")} />
        </div>
      ) : null}
      {state.status === "error" ? <p role="alert" className="text-xs text-danger-text">{state.message}</p> : null}
      <Button
        tone="ghost"
        ariaLabel={`${state.status === "ready" ? "Обновить фото" : "Показать фото"}: ${name}`}
        disabled={state.status === "loading"}
        onClick={() => void load()}
      >
        {state.status === "ready" ? "Обновить фото" : state.status === "loading" ? "Загружаем…" : "Показать фото"}
      </Button>
    </div>
  );
}
