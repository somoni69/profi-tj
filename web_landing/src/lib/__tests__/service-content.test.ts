import { describe, expect, it } from "vitest";
import { CITIES, allCategories, findCity } from "@/lib/catalog";
import { buildLlmsTxt } from "@/lib/llms";
import { VERIFIED_ANSWER, cityFaq, serviceContent, serviceFaq, serviceHeading } from "@/lib/service-content";

const SITE = "https://profi.tj";

describe("тексты услуг", () => {
  it.each(allCategories().map((category) => [category.slug, category] as const))(
    "%s: есть свой текст, а у услуги ещё и список задач",
    (_slug, category) => {
      const content = serviceContent(category);
      expect(content.ask).not.toContain("«");
      expect(content.tell.length).toBeGreaterThan(20);
      expect(content.jobs).toHaveLength(category.children.length > 0 ? 0 : 5);
    },
  );

  it("заголовки услуг в городе не повторяются", () => {
    const headings = allCategories().map((category) => serviceHeading(CITIES[0], category));
    expect(new Set(headings).size).toBe(headings.length);
  });

  it("новая категория без текста не роняет страницу", () => {
    const category = { ...allCategories()[1], slug: "novaya", name: { ru: "Новая", tg: "Нав" } };
    expect(serviceHeading(CITIES[0], category)).toBe("Новая в Душанбе");
    expect(serviceFaq(CITIES[0], category)).toHaveLength(4);
  });

  it("вопросы города склоняют его название", () => {
    expect(cityFaq(findCity("kulob")!)[0].q).toBe("Как найти мастера в Кулябе?");
  });
});

describe("ответы о проверке и оплате", () => {
  const texts = [
    ...cityFaq(CITIES[0]).map((item) => item.a),
    ...serviceFaq(CITIES[0], allCategories()[1]).map((item) => item.a),
    buildLlmsTxt(SITE),
  ];

  it("«Проверено» — это Instagram или Telegram, а не проверка администратором", () => {
    expect(VERIFIED_ANSWER).toMatch(/Instagram или Telegram/);
    for (const text of texts) expect(text).not.toMatch(/когда проверил мастера|паспорт/i);
  });

  it("не содержат устаревшую формулировку «платите только за работу» и говорят о бесплатном сервисе", () => {
    for (const text of texts) expect(text).not.toMatch(/платите только за работу/i);
    expect(cityFaq(CITIES[0])[2].a).toMatch(/бесплатный.*за заявку и контакты.*прямо мастеру/i);
    expect(serviceFaq(CITIES[0], allCategories()[1])[1].a).toMatch(
      /бесплатный.*за заявку и контакты.*прямо мастеру/i,
    );
  });
});

describe("/llms.txt", () => {
  const text = buildLlmsTxt(SITE);

  it("начинается с названия и описания, содержит все города и услуги", () => {
    expect(text.startsWith("# Profi TJ\n\n> ")).toBe(true);
    for (const city of CITIES) expect(text).toContain(`(${SITE}/${city.slug})`);
    for (const category of allCategories().filter((item) => item.children.length === 0)) {
      expect(text).toContain(`(${SITE}/dushanbe/${category.slug})`);
    }
  });

  it("честно говорит о бесплатном режиме, проверке и не раскрывает телефоны", () => {
    expect(text).toMatch(/бесплатный для клиентов и мастеров.*отклики.*контакты.*чаты/i);
    expect(text).toContain(`[Мастерам](${SITE}/master): бесплатная анкета`);
    expect(text).toContain("Проверены не все мастера");
    expect(text).not.toMatch(/\+992\d/);
    expect(text).not.toContain("undefined");
  });
});
