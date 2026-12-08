import { cookies } from "next/headers";

export const ADMIN_COOKIE = "profi_admin_token";

export function apiBase(): string | null {
  const url = process.env.API_URL?.trim().replace(/\/$/, "");
  return url ? url : null;
}

export function adminCookieOptions(): {
  httpOnly: true;
  sameSite: "lax";
  secure: boolean;
  path: "/";
  maxAge: number;
} {
  return {
    httpOnly: true,
    sameSite: "lax",
    secure: process.env.NODE_ENV === "production",
    path: "/",
    maxAge: 60 * 60 * 12,
  };
}

export async function backend(path: string, init: RequestInit = {}): Promise<Response> {
  const base = apiBase();
  if (!base) {
    return Response.json({ message: "API не настроен." }, { status: 503 });
  }

  const jar = await cookies();
  const token = jar.get(ADMIN_COOKIE)?.value;
  const headers = new Headers(init.headers);
  headers.set("Accept", "application/json");
  if (init.body) headers.set("Content-Type", "application/json");
  if (token) headers.set("Authorization", `Bearer ${token}`);

  return fetch(`${base}${path}`, { ...init, headers, cache: "no-store" });
}

export async function passthrough(response: Response): Promise<Response> {
  const body = await response.text();
  return new Response(body, {
    status: response.status,
    headers: {
      "Content-Type": response.headers.get("Content-Type") ?? "application/json",
      ...(response.headers.get("Retry-After")
        ? { "Retry-After": response.headers.get("Retry-After") as string }
        : {}),
    },
  });
}
