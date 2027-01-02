import { ADMIN_COOKIE, apiBase } from "@/lib/admin-backend";
import { isMediaKey } from "@/lib/media";
import { cookies } from "next/headers";

const TIMEOUT_MS = 20_000;
const IMAGE_TYPES = new Set(["image/jpeg", "image/png", "image/webp"]);

const notFound = () => new Response(null, { status: 404, headers: { "Cache-Control": "no-store" } });

/**
 * Фото мастера с адреса самой панели. Ходим только в /media своего API, по ключу
 * строгого вида. Токен не передаём: адрес публичный и перенаправляет в бакет.
 */
export async function GET(
  _request: Request,
  context: { params: Promise<{ key: string[] }> },
): Promise<Response> {
  const jar = await cookies();
  if (!jar.get(ADMIN_COOKIE)?.value) {
    return new Response(null, { status: 401, headers: { "Cache-Control": "no-store" } });
  }

  const key = (await context.params).key.join("/");
  const base = apiBase();
  if (!base || !isMediaKey(key)) return notFound();

  try {
    const upstream = await fetch(`${base}/media/${key}`, {
      cache: "no-store",
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    const type = upstream.headers.get("Content-Type")?.split(";")[0].trim() ?? "";
    if (!upstream.ok || !IMAGE_TYPES.has(type)) {
      await upstream.body?.cancel();
      return notFound();
    }
    // Имя файла случайное и не переиспользуется, поэтому кэш браузера не устареет.
    return new Response(upstream.body, {
      headers: { "Content-Type": type, "Cache-Control": "private, max-age=3600" },
    });
  } catch (error) {
    console.error("admin: фото не загрузилось", error);
    return new Response(null, { status: 502, headers: { "Cache-Control": "no-store" } });
  }
}
