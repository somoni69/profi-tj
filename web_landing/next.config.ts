import type { NextConfig } from "next";

const securityHeaders = [
  { key: "X-Content-Type-Options", value: "nosniff" },
  { key: "X-Frame-Options", value: "DENY" },
  { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
  { key: "Permissions-Policy", value: "camera=(), geolocation=(), microphone=()" },
  {
    key: "Strict-Transport-Security",
    value: "max-age=31536000; includeSubDomains; preload",
  },
  // Без restrict script-src: Next.js использует inline-скрипты/стили.
  // frame-ancestors + object-src + base-uri закрывают clickjacking и injection, не ломая SSR.
  {
    key: "Content-Security-Policy",
    value: "frame-ancestors 'none'; object-src 'none'; base-uri 'none'",
  },
];

/** Домены своих медиа: API и публичный бакет. Не заданы → remote-картинки запрещены. */
function mediaHosts(): string[] {
  const hosts = [process.env.NEXT_PUBLIC_API_URL, process.env.NEXT_PUBLIC_MEDIA_URL]
    .map((raw) => {
      try {
        return raw?.trim() ? new URL(raw.trim()).hostname : null;
      } catch {
        return null;
      }
    })
    .filter((host): host is string => host !== null);

  return [...new Set(hosts)];
}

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