const KEY = "profi-admin-session";

export interface AdminSession {
  name: string;
  phone: string;
}

export function readSession(): AdminSession | null {
  if (typeof window === "undefined") return null;
  const raw = window.sessionStorage.getItem(KEY);
  if (!raw) return null;
  try {
    const parsed = JSON.parse(raw) as AdminSession;
    if (typeof parsed.name === "string" && typeof parsed.phone === "string") return parsed;
    return null;
  } catch {
    return null;
  }
}

export function writeSession(session: AdminSession): void {
  window.sessionStorage.setItem(KEY, JSON.stringify(session));
}

export function clearSession(): void {
  window.sessionStorage.removeItem(KEY);
}
