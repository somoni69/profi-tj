import type { MetadataRoute } from "next";
import { getSiteUrl } from "@/lib/config";

/**
 * Боты ИИ-поиска и ассистентов. Правило «*» их и так пускает, но многие сайты
 * закрывают таких ботов, поэтому разрешение названо прямо: каталог и тексты
 * сайта можно читать и цитировать в ответах чатов.
 */
export const AI_BOTS = [
  // OpenAI: поиск ChatGPT, запросы пользователей, обучение
  "OAI-SearchBot",
  "ChatGPT-User",
  "GPTBot",
  // Anthropic
  "Claude-SearchBot",
  "Claude-User",
  "ClaudeBot",
  // Perplexity
  "PerplexityBot",
  "Perplexity-User",
  // Google Gemini, Apple Intelligence, Microsoft Copilot
  "Google-Extended",
  "Applebot",
  "Applebot-Extended",
  "Bingbot",
  // Остальные ассистенты и открытый архив, на котором они учатся
  "DuckAssistBot",
  "MistralAI-User",
  "Amazonbot",
  "meta-externalagent",
  "meta-externalfetcher",
  "CCBot",
];

export default function robots(): MetadataRoute.Robots {
  // Бот читает только свою группу правил, поэтому запрет повторяется в обеих.
  const access = { allow: "/", disallow: ["/api/"] };
  return {
    rules: [
      { userAgent: "*", ...access },
      { userAgent: AI_BOTS, ...access },
    ],
    sitemap: `${getSiteUrl()}/sitemap.xml`,
  };
}
