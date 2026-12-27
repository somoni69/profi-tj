import { describe, expect, it } from "vitest";
import robots, { AI_BOTS } from "@/app/robots";

describe("robots.txt", () => {
  const rules = robots().rules as { userAgent: string | string[]; allow: string; disallow: string[] }[];

  it("пускает всех ботов, включая ИИ-поиск, и закрывает только /api/", () => {
    expect(rules.map((rule) => rule.userAgent)).toEqual(["*", AI_BOTS]);
    for (const rule of rules) {
      expect(rule.allow).toBe("/");
      expect(rule.disallow).toEqual(["/api/"]);
    }
  });

  it.each(["OAI-SearchBot", "ChatGPT-User", "Claude-SearchBot", "PerplexityBot", "Google-Extended"])(
    "называет %s",
    (bot) => {
      expect(AI_BOTS).toContain(bot);
    },
  );
});
