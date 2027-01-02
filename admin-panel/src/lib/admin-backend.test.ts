import { afterEach, beforeEach, describe, expect, it } from "vitest";
import { checkAdminOtpLimit, isAllowedDeskAction, resetAdminOtpLimit, trustedClientIp } from "./admin-backend";

const UUID = "018f5a10-7c2a-7a11-8b01-000000000001";

beforeEach(() => {
  resetAdminOtpLimit();
});

afterEach(() => {
  delete process.env.TRUSTED_IP_HEADER;
  resetAdminOtpLimit();
});

describe("isAllowedDeskAction", () => {
  it("пропускает только известные действия над известными ресурсами", () => {
    const allowed: Array<["POST" | "PATCH", string[]]> = [
      ["POST", ["users", UUID, "block"]],
      ["POST", ["users", UUID, "unblock"]],
      ["POST", ["orders", UUID, "cancel"]],
      ["POST", ["verifications", UUID, "approve"]],
      ["POST", ["verifications", UUID, "reject"]],
      ["POST", ["reports", UUID, "resolve"]],
      ["POST", ["reports", UUID, "dismiss"]],
      ["POST", ["reports", UUID, "hide-review"]],
      ["POST", ["masters", UUID, "approve"]],
      ["POST", ["masters", UUID, "decline"]],
      ["POST", ["leads", UUID, "contacted"]],
      ["POST", ["requests", UUID, "contacted"]],
      ["PATCH", ["categories", UUID]],
    ];
    for (const [method, path] of allowed) {
      expect(isAllowedDeskAction(method, path)).toBe(true);
    }
  });

  it("отклоняет неизвестные ресурсы и действия", () => {
    expect(isAllowedDeskAction("POST", ["wallets", UUID, "credit"])).toBe(false);
    expect(isAllowedDeskAction("POST", ["purchases", UUID, "paid"])).toBe(false);
    expect(isAllowedDeskAction("POST", ["users", UUID, "delete"])).toBe(false);
    expect(isAllowedDeskAction("POST", ["users", UUID, "make-admin"])).toBe(false);
    expect(isAllowedDeskAction("POST", ["categories", UUID, "delete"])).toBe(false);
    expect(isAllowedDeskAction("POST", ["constructor", UUID, "call"])).toBe(false);
    expect(isAllowedDeskAction("POST", ["toString", UUID, "valueOf"])).toBe(false);
    expect(isAllowedDeskAction("POST", ["__proto__", UUID, "pollute"])).toBe(false);
  });

  it("отклоняет не-UUID идентификатор", () => {
    expect(isAllowedDeskAction("POST", ["users", "1", "block"])).toBe(false);
    expect(isAllowedDeskAction("POST", ["users", "abc", "block"])).toBe(false);
    expect(isAllowedDeskAction("PATCH", ["categories", "not-a-uuid"])).toBe(false);
  });

  it("отклоняет обход пути и лишние сегменты", () => {
    expect(isAllowedDeskAction("POST", ["users", UUID, "..", "block"])).toBe(false);
    expect(isAllowedDeskAction("POST", ["users", UUID, "block", "extra"])).toBe(false);
    expect(isAllowedDeskAction("POST", ["users", UUID, "block/../../admin"])).toBe(false);
    expect(isAllowedDeskAction("POST", ["users", UUID, "block\\..\\admin"])).toBe(false);
    expect(isAllowedDeskAction("POST", ["users", "", "block"])).toBe(false);
    expect(isAllowedDeskAction("POST", ["users"])).toBe(false);
  });

  it("PATCH разрешён только для категорий", () => {
    expect(isAllowedDeskAction("PATCH", ["users", UUID])).toBe(false);
    expect(isAllowedDeskAction("PATCH", ["orders", UUID])).toBe(false);
  });
});

describe("trustedClientIp", () => {
  it("без TRUSTED_IP_HEADER не читает ничего", () => {
    const headers = new Headers({ "X-Forwarded-For": "203.0.113.10" });
    expect(trustedClientIp(headers)).toBeNull();
  });

  it("берёт последний IP из доверенного заголовка", () => {
    process.env.TRUSTED_IP_HEADER = "x-vercel-forwarded-for";
    const headers = new Headers({ "X-Vercel-Forwarded-For": "198.51.100.1, 203.0.113.10" });
    expect(trustedClientIp(headers)).toBe("203.0.113.10");
  });

  it("игнорирует клиентский X-Forwarded-For", () => {
    process.env.TRUSTED_IP_HEADER = "x-vercel-forwarded-for";
    const headers = new Headers({
      "X-Forwarded-For": "198.51.100.77",
      "X-Vercel-Forwarded-For": "203.0.113.10",
    });
    expect(trustedClientIp(headers)).toBe("203.0.113.10");
  });

  it("отбрасывает невалидный IP", () => {
    process.env.TRUSTED_IP_HEADER = "x-vercel-forwarded-for";
    expect(trustedClientIp(new Headers({ "X-Vercel-Forwarded-For": "999.1.1.1" }))).toBeNull();
    expect(trustedClientIp(new Headers({ "X-Vercel-Forwarded-For": "not-an-ip" }))).toBeNull();
    expect(trustedClientIp(new Headers({ "X-Vercel-Forwarded-For": "a".repeat(60) }))).toBeNull();
  });

  it("принимает IPv6", () => {
    process.env.TRUSTED_IP_HEADER = "x-vercel-forwarded-for";
    expect(trustedClientIp(new Headers({ "X-Vercel-Forwarded-For": "2001:db8::1" }))).toBe("2001:db8::1");
  });
});

describe("checkAdminOtpLimit", () => {
  it("без IP упирается в общий котёл и отдаёт Retry-After", () => {
    const headers = new Headers();
    for (let i = 0; i < 20; i += 1) {
      expect(checkAdminOtpLimit(headers).allowed).toBe(true);
    }
    const blocked = checkAdminOtpLimit(headers);
    expect(blocked.allowed).toBe(false);
    expect(blocked.retryAfter).toBeGreaterThan(0);
  });

  it("лимит на IP не делится с общим котлом", () => {
    process.env.TRUSTED_IP_HEADER = "x-vercel-forwarded-for";
    const ip = new Headers({ "X-Vercel-Forwarded-For": "203.0.113.10" });
    for (let i = 0; i < 5; i += 1) {
      expect(checkAdminOtpLimit(ip).allowed).toBe(true);
    }
    expect(checkAdminOtpLimit(ip).allowed).toBe(false);
    // Другой IP не заблокирован.
    const other = new Headers({ "X-Vercel-Forwarded-For": "203.0.113.11" });
    expect(checkAdminOtpLimit(other).allowed).toBe(true);
  });
});
