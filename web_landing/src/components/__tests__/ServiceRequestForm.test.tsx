import { cleanup, render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import ServiceRequestForm from "@/components/ServiceRequestForm";
import { resetCity } from "@/lib/use-city";

const fetchMock = vi.fn();

beforeEach(() => {
  fetchMock.mockReset();
  fetchMock.mockResolvedValue(Response.json({ status: "submitted" }, { status: 201 }));
  vi.stubGlobal("fetch", fetchMock);
  render(<ServiceRequestForm citySlug="khujand" />);
});

afterEach(() => {
  vi.unstubAllGlobals();
});

const send = (user: ReturnType<typeof userEvent.setup>) =>
  user.click(screen.getByRole("button", { name: "Отправить заявку" }));

describe("ServiceRequestForm", () => {
  it("угадывает услугу по описанию и отправляет её", async () => {
    const user = userEvent.setup();
    await user.type(screen.getByLabelText(/Что нужно/), "Искрит розетка");
    expect(screen.getByLabelText(/Услуга/)).toHaveValue("elektriki");

    await user.type(screen.getByLabelText(/Телефон/), "901234567");
    await send(user);

    expect(await screen.findByRole("status")).toBeInTheDocument();
    expect(JSON.parse(fetchMock.mock.calls[0][1].body)).toMatchObject({
      city_slug: "khujand",
      category_slug: "elektriki",
    });
  });

  it("выбор человека важнее догадки", async () => {
    const user = userEvent.setup();
    await user.selectOptions(screen.getByLabelText(/Услуга/), "melkiy-remont");
    await user.type(screen.getByLabelText(/Что нужно/), "Искрит розетка");

    expect(screen.getByLabelText(/Услуга/)).toHaveValue("melkiy-remont");
  });

  it("на странице города не спрашивает город", () => {
    expect(screen.queryByLabelText(/Город/)).toBeNull();
  });

  it("без услуги не отправляет и ведёт к списку", async () => {
    const user = userEvent.setup();
    await user.type(screen.getByLabelText(/Что нужно/), "Помогите пожалуйста");
    await user.type(screen.getByLabelText(/Телефон/), "901234567");
    await send(user);

    expect(screen.getByRole("alert")).toHaveTextContent("Выберите услугу");
    expect(screen.getByLabelText(/Услуга/)).toHaveFocus();
    expect(fetchMock).not.toHaveBeenCalled();
  });
});

describe("ServiceRequestForm на главной", () => {
  it("показывает город и отправляет выбранный", async () => {
    cleanup();
    resetCity();
    render(<ServiceRequestForm />);
    const user = userEvent.setup();
    expect(screen.getByLabelText(/Город/)).toHaveValue("dushanbe");

    await user.selectOptions(screen.getByLabelText(/Город/), "khujand");
    await user.type(screen.getByLabelText(/Что нужно/), "Искрит розетка");
    await user.type(screen.getByLabelText(/Телефон/), "901234567");
    await send(user);

    expect(await screen.findByRole("status")).toBeInTheDocument();
    expect(JSON.parse(fetchMock.mock.calls[0][1].body).city_slug).toBe("khujand");
    resetCity();
  });
});
