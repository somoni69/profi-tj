import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import ClientRequestForm from "@/components/ClientRequestForm";

const fetchMock = vi.fn();

beforeEach(() => {
  fetchMock.mockReset();
  vi.stubGlobal("fetch", fetchMock);
  render(<ClientRequestForm citySlug="khujand" categorySlug="elektriki" />);
});

afterEach(() => {
  vi.unstubAllGlobals();
});

async function fillAndSend() {
  const user = userEvent.setup();
  await user.type(screen.getByLabelText(/Что нужно/), "Искрит розетка");
  await user.type(screen.getByLabelText(/Телефон/), "901234567");
  await user.click(screen.getByRole("button", { name: "Отправить заявку" }));
}

describe("ClientRequestForm", () => {
  it("до загрузки скриптов телефон не может попасть в адрес страницы", () => {
    expect(screen.getByRole("form", { name: "Заявка на мастера" })).toHaveAttribute("method", "post");
  });

  it("пустую форму не отправляет и ставит фокус на первое поле", async () => {
    await userEvent.setup().click(screen.getByRole("button", { name: "Отправить заявку" }));

    expect(screen.getAllByRole("alert")).toHaveLength(2);
    expect(screen.getByLabelText(/Что нужно/)).toHaveFocus();
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("отправляет город и услугу страницы и показывает номер для проверки", async () => {
    fetchMock.mockResolvedValue(Response.json({ status: "submitted" }, { status: 201 }));
    await fillAndSend();

    expect(await screen.findByRole("status")).toHaveTextContent("+992 90 123 45 67");
    expect(screen.getByRole("status")).toHaveFocus();
    expect(JSON.parse(fetchMock.mock.calls[0][1].body)).toMatchObject({
      phone: "+992901234567",
      city_slug: "khujand",
      category_slug: "elektriki",
      description: "Искрит розетка",
    });
  });

  it("при сбое сохраняет введённое и не пишет, что заявка принята", async () => {
    fetchMock.mockResolvedValue(
      Response.json({ status: "error", message: "Сервис временно недоступен." }, { status: 502 }),
    );
    await fillAndSend();

    expect(await screen.findByRole("alert")).toHaveTextContent("Заявка не отправлена");
    expect(screen.getByLabelText(/Что нужно/)).toHaveValue("Искрит розетка");
    expect(screen.queryByRole("status")).toBeNull();
  });
});
