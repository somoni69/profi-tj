import type { NextConfig } from "next";
import { mediaHosts } from "./src/lib/config";

const securityHeaders = [
  { key: "X-Content-Type-Options", value: "nosniff" },
  { key: "X-Frame-Options", value: "DENY" },
  { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
  { key: "Permissions-Policy", value: "camera=(), geolocation=(), microphone=()" },
  {
    key: "Strict-Transport-Security",
    // Без preload: токен preload нельзя отозвать почти наверняка (браузеры
    // кэшируют его годами), а включать его можно только после подтверждения
    // домена и готовности отдавать его со всех поддоменов. max-age и
    // includeSubDomains оставляем — этого достаточно для перехода на HTTPS.
    value: "max-age=31536000; includeSubDomains",
  },
  // CSP без nonce: Next.js использует inline-скрипты/стили, поэтому
  // 'unsafe-inline' для script-src/style-src — сознательный компромисс.
  // Остальные директивы ограничивают источники и форму (аудит W-M3).
  {
    key: "Content-Security-Policy",
    value: [
      "default-src 'self'",
      "script-src 'self' 'unsafe-inline'",
      "style-src 'self' 'unsafe-inline'",
      "img-src 'self' data: https:",
      "font-src 'self'",
      "connect-src 'self'",
      "form-action 'self'",
      "frame-ancestors 'none'",
      "object-src 'none'",
      "base-uri 'self'",
    ].join("; "),
  },
];

const nextConfig: NextConfig = {
  poweredByHeader: false,
  // Аватары/портфолио с R2/API (аудит L21). Открытый hostname "**" превращал
  // /_next/image в чужой прокси — разрешаем только свои домены из env.
  images: {
    remotePatterns: mediaHosts().map((hostname) => ({
      protocol: "https" as const,
      hostname,
    })),
  },
  async headers() {
    return [
      {
        source: "/:path*",
        headers: securityHeaders,
      },
    ];
  },
};

export default nextConfig;
