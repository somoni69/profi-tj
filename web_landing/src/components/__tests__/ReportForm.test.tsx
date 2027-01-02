import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import ReportForm from "@/components/ReportForm";

const REPORTABLE_ID = "018f5a10-7c2a-7a11-8b01-000000000001";

const fetchMock = vi.fn();

beforeEach(() => {
  fetchMock.mockReset();
  vi.stubGlobal("fetch", fetchMock);
});

afterEach(() => {
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
});

describe("ReportForm: клиентская валидация", () => {
  it("пустой идентификатор → ошибка, запрос не отправляется", async () => {
    const user = userEvent.setup();
    render(<ReportForm />);
    await user.click(screen.getByRole("button", { name: "Отправить жалобу" }));

    expect(screen.getByText("Укажите объект жалобы")).toBeInTheDocument();
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("некорректный идентификатор → ошибка, запрос не отправляется", async () => {
    const user = userEvent.setup();
    render(<ReportForm initialId="не-uuid" />);
    await user.click(screen.getByRole("button", { name: "Отправить жалобу" }));

    expect(screen.getByText(/Идентификатор должен быть UUID/)).toBeInTheDocument();
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("с анкеты мастера технический номер не показываем", () => {
    render(<ReportForm initialId={REPORTABLE_ID} />);
    expect(screen.queryByLabelText(/Идентификатор/)).toBeNull();
    expect(screen.getByText("анкета мастера")).toBeInTheDocument();
  });

  it("логин не требуется: в форме нет полей телефона и пароля", () => {
    render(<ReportForm initialId={REPORTABLE_ID} />);
    expect(screen.queryByLabelText(/Телефон/i)).not.toBeInTheDocument();
    expect(screen.queryByLabelText(/Пароль/i)).not.toBeInTheDocument();
  });
});

describe("ReportForm: отправка", () => {
  it("редактирование идентификатора снимает ошибку", async () => {
    const user = userEvent.setup();
    render(<ReportForm />);
    await user.click(screen.getByRole("button", { name: "Отправить жалобу" }));
    expect(screen.getByText("Укажите объект жалобы")).toBeInTheDocument();

    await user.type(screen.getByLabelText(/Идентификатор/), "a");
    expect(screen.queryByText("Укажите объект жалобы")).not.toBeInTheDocument();
  });

  it("валидная жалоба уходит на /api/report и показывается подтверждение", async () => {
    fetchMock.mockResolvedValue({
      ok: true,
      json: async () => ({ status: "submitted" }),
    } as unknown as Response);

    const user = userEvent.setup();
    render(<ReportForm initialType="user" initialId={REPORTABLE_ID} />);
    await user.selectOptions(screen.getByLabelText(/Причина/), "fraud");
    await user.type(screen.getByLabelText(/Комментарий/), "Просит предоплату на карту");
    await user.click(screen.getByRole("button", { name: "Отправить жалобу" }));

    await waitFor(() => expect(fetchMock).toHaveBeenCalledTimes(1));
    const [url, init] = fetchMock.mock.calls[0];
    expect(url).toBe("/api/report");
    expect(init.method).toBe("POST");
    expect(init.signal).toBeDefined();
    expect(JSON.parse(init.body)).toMatchObject({
      reportable_type: "user",
      reportable_id: REPORTABLE_ID,
      reason: "fraud",
      comment: "Просит предоплату на карту",
    });
    expect(await screen.findByText("Жалоба отправлена")).toBeInTheDocument();
  });

  it("ошибка сервера показывается пользователю, успех не имитируется", async () => {
    fetchMock.mockResolvedValue({
      ok: false,
      json: async () => ({
        status: "error",
        message: "Сервис жалоб временно недоступен. Попробуйте позже.",
      }),
    } as unknown as Response);

    const user = userEvent.setup();
    render(<ReportForm initialId={REPORTABLE_ID} />);
    await user.click(screen.getByRole("button", { name: "Отправить жалобу" }));

    expect(await screen.findByText("Жалоба не отправлена")).toBeInTheDocument();
    expect(
      screen.getByText("Сервис жалоб временно недоступен. Попробуйте позже."),
    ).toBeInTheDocument();
    expect(screen.queryByText("Жалоба отправлена")).not.toBeInTheDocument();
  });

  it("недоступность сети не выдаётся за успех", async () => {
    fetchMock.mockRejectedValue(new Error("network"));

    const user = userEvent.setup();
    render(<ReportForm initialId={REPORTABLE_ID} />);
    await user.click(screen.getByRole("button", { name: "Отправить жалобу" }));

    expect(await screen.findByText("Жалоба не отправлена")).toBeInTheDocument();
    expect(
      screen.getByText("Не удалось связаться с сервером. Попробуйте ещё раз чуть позже."),
    ).toBeInTheDocument();
  });
});
