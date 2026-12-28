import { afterEach, describe, expect, it, vi } from "vitest";
import { submitForm } from "@/lib/submit-form";

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("submitForm", () => {
  it("возвращает ответ обработчика и не ждёт его вечно", async () => {
    const fetchMock = vi.fn().mockResolvedValue(Response.json({ status: "submitted" }, { status: 201 }));
    vi.stubGlobal("fetch", fetchMock);

    expect(await submitForm("/api/leads", { a: 1 })).toEqual({ status: "submitted" });
    expect(fetchMock.mock.calls[0][1].signal).toBeInstanceOf(AbortSignal);
  });

  it("обрыв связи и таймаут — просит проверить интернет", async () => {
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new DOMException("timeout", "TimeoutError")));

    const result = await submitForm("/api/leads", {});
    expect(result.status).toBe("error");
    expect(result.message).toContain("Проверьте интернет");
  });

  it("страница ошибки хостинга вместо JSON — это сбой сервиса, а не интернета", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(new Response("<h1>504</h1>", { status: 504 })));

    const result = await submitForm("/api/leads", {});
    expect(result.status).toBe("error");
    expect(result.message).not.toContain("интернет");
  });
});
