import type { NextConfig } from "next";

const securityHeaders = [
  { key: "X-Content-Type-Options", value: "nosniff" },
  { key: "X-Frame-Options", value: "DENY" },
  { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
  { key: "Permissions-Policy", value: "camera=(), geolocation=(), microphone=()" },
  {
    key: "Strict-Transport-Security",
    // preload намеренно не включаем: токен почти невозможно отозвать,
    // а подтверждения домена у нас нет (см. web_landing/next.config.ts).
    value: "max-age=31536000; includeSubDomains",
  },
  {
    key: "Content-Security-Policy",
    // Полная политика, как на лендинге: админка рендерит строки из API
    // (имена, заголовки заказов, тексты жалоб), поэтому ограничиваем источники.
    // 'unsafe-inline' для script/style — сознательный компромисс: Next.js
    // отдаёт инлайн-скрипты и стили, nonce потребовал бы рендера на каждый запрос.
    // connect-src 'self': браузер ходит только в свои Next-роуты, Laravel —
    // серверным прокси. Фото мастеров тоже идут через свой /api/media, поэтому
    // img-src не открыт ни для API, ни для бакета.
    value: [
      "default-src 'self'",
      "script-src 'self' 'unsafe-inline'",
      "style-src 'self' 'unsafe-inline'",
      "img-src 'self' data:",
      "font-src 'self'",
      "connect-src 'self'",
      "form-action 'self'",
      "frame-ancestors 'none'",
      "object-src 'none'",
      "base-uri 'none'",
    ].join("; "),
  },
];

const nextConfig: NextConfig = {
  poweredByHeader: false,
  async headers() {
    return [{ source: "/:path*", headers: securityHeaders }];
  },
};

export default nextConfig;
