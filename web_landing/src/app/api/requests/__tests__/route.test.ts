import { afterEach, describe, expect, it, vi } from "vitest";
import { POST } from "@/app/api/requests/route";
import { resetMemoryRateLimit } from "@/lib/rate-limit";

const VALID = {
  phone: "+992 90 123 45 67",
  city_slug: "dushanbe",
  category_slug: "santekhniki",
  description: "  Течёт кран на кухне  ",
};

const send = (body: unknown) =>
  POST(new Request("http://localhost/api/requests", { method: "POST", body: JSON.stringify(body) }));

const sendHtmlForm = (fields: Record<string, string>) =>
  POST(
    new Request("http://localhost/api/requests", {
      method: "POST",
      body: new URLSearchParams(fields),
    }),
  );

function stubBackend(response: Response) {
  vi.stubEnv("NEXT_PUBLIC_API_URL", "https://api.example.tj");
  const fetchMock = vi.fn().mockResolvedValue(response);
  vi.stubGlobal("fetch", fetchMock);
  return fetchMock;
}

afterEach(() => {
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
  resetMemoryRateLimit("requests");
});

describe("POST /api/requests", () => {
  it("отправляет в бэкенд только проверенные поля", async () => {
    const fetchMock = stubBackend(Response.json({ data: { id: "r1" } }, { status: 201 }));

    const response = await send({ ...VALID, status: "contacted" });

    expect(response.status).toBe(201);
    expect(fetchMock.mock.calls[0][0]).toBe("https://api.example.tj/api/v1/requests");
    expect(JSON.parse(fetchMock.mock.calls[0][1].body)).toEqual({
      phone: "+992901234567",
      city_slug: "dushanbe",
      category_slug: "santekhniki",
      description: "Течёт кран на кухне",
    });
  });

  it("без описания или с чужим городом — 422 и без похода в бэкенд", async () => {
    const fetchMock = stubBackend(Response.json({}, { status: 201 }));

    expect((await send({ ...VALID, description: "кр" })).status).toBe(422);
    expect((await send({ ...VALID, city_slug: "moscow" })).status).toBe(422);
    expect((await send({ ...VALID, description: 5 })).status).toBe(422);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("форма без скриптов: принимает поля HTML-формы и отвечает страницей", async () => {
    const fetchMock = stubBackend(Response.json({ data: { id: "r1" } }, { status: 201 }));

    const response = await sendHtmlForm({ ...VALID, note: "Клиент выбрал мастера: Далер" });

    expect(response.status).toBe(201);
    expect(response.headers.get("Content-Type")).toContain("text/html");
    expect(await response.text()).toContain("Заявка отправлена");
    expect(JSON.parse(fetchMock.mock.calls[0][1].body)).toEqual({
      phone: "+992901234567",
      city_slug: "dushanbe",
      category_slug: "santekhniki",
      description: "Течёт кран на кухне\n\nКлиент выбрал мастера: Далер",
    });
  });

  it("форма без скриптов: отказ виден, чужой текст в разметку не попадает", async () => {
    const fetchMock = stubBackend(
      Response.json({ message: "<img src=x onerror=alert(1)>" }, { status: 422 }),
    );

    const invalid = await sendHtmlForm({ ...VALID, phone: "+992 " });
    expect(invalid.status).toBe(422);
    expect(await invalid.text()).toContain("Заявка не отправлена");
    expect(fetchMock).not.toHaveBeenCalled();

    const rejected = await (await sendHtmlForm(VALID)).text();
    expect(rejected).not.toContain("<img");
  });

  it("бэкенд ещё не умеет принимать заявки (404) — честная ошибка, а не успех", async () => {
    stubBackend(Response.json({ message: "Not Found" }, { status: 404 }));

    const response = await send(VALID);
    expect(response.status).toBe(502);
    expect((await response.json()).status).toBe("error");
  });

  it("без API честно отвечает not_launched, бота не пускает", async () => {
    vi.stubEnv("NEXT_PUBLIC_API_URL", "");
    expect((await (await send(VALID)).json()).status).toBe("not_launched");

    const fetchMock = stubBackend(Response.json({}, { status: 201 }));
    expect((await send({ ...VALID, trap_field: "spam" })).status).toBe(201);
    expect(fetchMock).not.toHaveBeenCalled();
  });
});
