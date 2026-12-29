/** Те же папки и имена, что у GET /media/{ключ} в Laravel (MediaController). */
const KEY = "[a-z]+/[0-9a-f-]{36}/[A-Za-z0-9]{40}\\.(?:jpg|jpeg|png|webp)";
const MEDIA_KEY = new RegExp(`^${KEY}$`);
const MEDIA_URL = new RegExp(`/media/(${KEY})$`);

export function isMediaKey(key: string): boolean {
  return MEDIA_KEY.test(key);
}

/**
 * Фото показываем со своего адреса, через /api/media. Иначе CSP пришлось бы
 * открыть и для API, и для бакета, куда API перенаправляет.
 * null — ссылка не из нашего хранилища.
 */
export function mediaSrc(url: string | null | undefined): string | null {
  const key = url ? MEDIA_URL.exec(url)?.[1] : undefined;
  return key ? `/api/media/${key}` : null;
}
