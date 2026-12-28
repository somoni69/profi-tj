import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import MasterLeadForm from "@/components/MasterLeadForm";

const fetchMock = vi.fn();

beforeEach(() => {
  fetchMock.mockReset();
  vi.stubGlobal("fetch", fetchMock);
});

afterEach(() => {
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
});

async function fillValidForm(user: ReturnType<typeof userEvent.setup>) {
  await user.type(screen.getByLabelText(/Ваше имя/), "Далер");
  await user.type(screen.getByLabelText(/Телефон/), "901234567");
  await user.selectOptions(screen.getByLabelText(/Город/), "dushanbe");
  await user.selectOptions(screen.getByLabelText(/Категория услуг/), "santekhniki");
  await user.type(screen.getByLabelText(/Опыт/), "5");
}

describe("MasterLeadForm: клиентская валидация", () => {
  it("пустая отправка показывает ошибки обязательных полей и не шлёт запрос", async () => {
    const user = userEvent.setup();
    render(<MasterLeadForm />);
    await user.click(screen.getByRole("button", { name: "Отправить анкету" }));

    const alertTexts = screen.getAllByRole("alert").map((element) => element.textContent);
    expect(alertTexts).toHaveLength(4); // имя, телефон, город, категория (опыт опционален, M27)
    expect(alertTexts).toContain("Укажите имя (минимум 2 символа)");
    expect(alertTexts).toContain("Выберите город");
    expect(alertTexts).toContain("Выберите категорию услуг");
    expect(document.activeElement).toBe(screen.getByLabelText(/Ваше имя/));
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("маска телефона форматирует ввод в +992 XX XXX XX XX", async () => {
    const user = userEvent.setup();
    render(<MasterLeadForm />);
    const phone = screen.getByLabelText(/Телефон/);
    await user.type(phone, "901234567");
    expect(phone).toHaveValue("+992 90 123 45 67");
  });

  it("неверный опыт даёт ошибку", async () => {
    const user = userEvent.setup();
    render(<MasterLeadForm />);
    await fillValidForm(user);
    const experience = screen.getByLabelText(/Опыт/);
    await user.clear(experience);
    await user.type(experience, "99");
    await user.click(screen.getByRole("button", { name: "Отправить анкету" }));
    expect(
      screen.getByText("Укажите опыт в годах (целое число от 0 до 60)"),
    ).toBeInTheDocument();
    expect(fetchMock).not.toHaveBeenCalled();
  });
});

describe("MasterLeadForm: честные статусы отправки", () => {
  it("валидная форма шлёт POST /api/leads с нормализованным телефоном", async () => {
    fetchMock.mockResolvedValue({
      ok: true,
      json: async () => ({ status: "submitted" }),
    } as unknown as Response);
    const user = userEvent.setup();
    render(<MasterLeadForm />);
    await fillValidForm(user);
    await user.click(screen.getByRole("button", { name: "Отправить анкету" }));

    await waitFor(() => expect(fetchMock).toHaveBeenCalledTimes(1));
    const [url, init] = fetchMock.mock.calls[0];
    expect(url).toBe("/api/leads");
    expect(init.method).toBe("POST");
    expect(JSON.parse(init.body)).toMatchObject({
      name: "Далер",
      phone: "+992901234567",
      city_slug: "dushanbe",
      category_slug: "santekhniki",
      experience_years: 5,
    });
    expect(await screen.findByText("Заявка отправлена!")).toBeInTheDocument();
    // Анкета выше экрана телефона: ответ сам попадает на экран.
    expect(screen.getByRole("status")).toHaveFocus();
  });

  it("not_launched без Telegram-ссылки: честный текст, без имитации успеха", async () => {
    vi.stubEnv("NEXT_PUBLIC_TELEGRAM_URL", "");
    fetchMock.mockResolvedValue({
      ok: true,
      json: async () => ({ status: "not_launched", telegram_url: null }),
    } as unknown as Response);
    const user = userEvent.setup();
    render(<MasterLeadForm />);
    await fillValidForm(user);
    await user.click(screen.getByRole("button", { name: "Отправить анкету" }));

    expect(await screen.findByText("Сервис ещё не запущен")).toBeInTheDocument();
    expect(screen.queryByRole("link", { name: /Telegram/i })).not.toBeInTheDocument();
    expect(screen.queryByText("Заявка отправлена!")).not.toBeInTheDocument();
  });

  it("not_launched с NEXT_PUBLIC_TELEGRAM_URL показывает ссылку", async () => {
    vi.stubEnv("NEXT_PUBLIC_TELEGRAM_URL", "https://t.me/profitj");
    fetchMock.mockResolvedValue({
      ok: true,
      json: async () => ({ status: "not_launched", telegram_url: "https://t.me/profitj" }),
    } as unknown as Response);
    const user = userEvent.setup();
    render(<MasterLeadForm />);
    await fillValidForm(user);
    await user.click(screen.getByRole("button", { name: "Отправить анкету" }));

    const link = await screen.findByRole("link", { name: "наш Telegram" });
    expect(link).toHaveAttribute("href", "https://t.me/profitj");
    expect(
      screen.getByText("Сервис ещё не запущен. Напишите нам в Telegram"),
    ).toBeInTheDocument();
  });

  it("ошибка сети не выдаётся за успех", async () => {
    fetchMock.mockRejectedValue(new Error("network"));
    const user = userEvent.setup();
    render(<MasterLeadForm />);
    await fillValidForm(user);
    await user.click(screen.getByRole("button", { name: "Отправить анкету" }));

    expect(await screen.findByText("Не получилось отправить заявку")).toBeInTheDocument();
    // Анкета остаётся на экране: повторить можно той же кнопкой.
    expect(screen.getByLabelText(/Ваше имя/)).toHaveValue("Далер");
    expect(screen.getByRole("button", { name: "Отправить анкету" })).toBeEnabled();
    expect(screen.queryByText("Заявка отправлена!")).not.toBeInTheDocument();
  });
});