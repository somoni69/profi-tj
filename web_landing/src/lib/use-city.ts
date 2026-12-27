"use client";

import { useSyncExternalStore } from "react";
import { findCity } from "./catalog";

/** Город посетителя: один на весь сайт, выбирается в шапке и помнится в браузере. */
const STORAGE_KEY = "profi_city";
export const DEFAULT_CITY = "dushanbe";

const listeners = new Set<() => void>();
let memory: string | null = null;

function readCity(): string {
  if (memory) return memory;
  try {
    const saved = window.localStorage.getItem(STORAGE_KEY);
    if (saved && findCity(saved)) return saved;
  } catch {
    // Хранилище закрыто настройками браузера: город живёт до перезагрузки.
  }
  return DEFAULT_CITY;
}

export function setCity(slug: string): void {
  if (!findCity(slug) || slug === readCity()) return;
  memory = slug;
  try {
    window.localStorage.setItem(STORAGE_KEY, slug);
  } catch {
    // См. readCity.
  }
  listeners.forEach((listener) => listener());
}

/** Для тестов: забыть выбранный город. */
export function resetCity(): void {
  memory = null;
  window.localStorage.removeItem(STORAGE_KEY);
  listeners.forEach((listener) => listener());
}

function subscribe(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

/** На сервере и при гидратации — Душанбе, затем сохранённый выбор. */
export function useCity(): string {
  return useSyncExternalStore(subscribe, readCity, () => DEFAULT_CITY);
}
