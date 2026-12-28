import { render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactElement } from "react";
import { renderToString } from "react-dom/server";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import ClientRequestForm from "@/components/ClientRequestForm";
import MasterLeadForm from "@/components/MasterLeadForm";
import ReportForm from "@/components/ReportForm";
import SearchBar from "@/components/SearchBar";
import ServiceRequestForm from "@/components/ServiceRequestForm";
import { resetCity, setCity } from "@/lib/use-city";

const pushMock = vi.fn();
vi.mock("next/navigation", () => ({ useRouter: () => ({ push: pushMock }) }));

const fetchMock = vi.fn();

beforeEach(() => {
  resetCity();
  pushMock.mockReset();
  fetchMock.mockReset();
  fetchMock.mockImplementation(async () => Response.json({ status: "submitted" }, { status: 201 }));
  vi.stubGlobal("fetch", fetchMock);
});

afterEach(() => {
  vi.unstubAllGlobals();
});

/** Медленный интернет: разметка с сервера, человек заполняет поля, затем оживает React. */
function typeThenLoad(ui: ReactElement, typed: Record<string, string>) {
  const container = document.createElement("div");
  document.body.append(container);
  container.innerHTML = renderToString(ui);
  for (const [name, value] of Object.entries(typed)) {
    container.querySelector<HTMLInputElement>(`[name="${name}"]`)!.value = value;
  }
  render(ui, { container, hydrate: true });
}

const sentBody = async () => {
  await waitFor(() => expect(fetchMock).toHaveBeenCalledTimes(1));
  return JSON.parse(fetchMock.mock.calls[0][1].body);
};

const click = (name: string) => userEvent.setup().click(screen.getByRole("button", { name }));

describe("введённое до загрузки скриптов не теряется", () => {
  it("заявка на странице услуги", async () => {
    typeThenLoad(<ClientRequestForm citySlug="khujand" categorySlug="elektriki" />, {
      description: "Искрит розетка",
      phone: "901234567",
    });
    await click("Отправить заявку");

    expect(await sentBody()).toMatchObject({
      phone: "+992901234567",
      city_slug: "khujand",
      category_slug: "elektriki",
      description: "Искрит розетка",
    });
  });

  it("заявка на главной: услуга и город, выбранные руками", async () => {
    typeThenLoad(<ServiceRequestForm />, {
      description: "Искрит розетка",
      category_slug: "melkiy-remont",
      city_slug: "kulob",
      phone: "901234567",
    });
    await click("Отправить заявку");

    expect(await sentBody()).toMatchObject({ category_slug: "melkiy-remont", city_slug: "kulob" });
  });

  it("сохранённый раньше город не стирает текст и сам не сбрасывается", async () => {
    setCity("khujand");
    typeThenLoad(<ServiceRequestForm />, { description: "Искрит розетка", phone: "901234567" });

    expect(await screen.findByLabelText(/Город/)).toHaveValue("khujand");
    expect(screen.getByLabelText(/Что нужно/)).toHaveValue("Искрит розетка");
    // Услуга угадана по восстановленному тексту.
    expect(screen.getByLabelText(/Услуга/)).toHaveValue("elektriki");
  });

  it("анкета мастера", async () => {
    typeThenLoad(<MasterLeadForm />, {
      name: "Далер",
      phone: "901234567",
      city_slug: "khujand",
      category_slug: "elektriki",
      experience_years: "5",
    });
    await click("Отправить анкету");

    expect(await sentBody()).toMatchObject({
      name: "Далер",
      phone: "+992901234567",
      city_slug: "khujand",
      category_slug: "elektriki",
      experience_years: 5,
    });
  });

  it("жалоба: объект из ссылки остаётся, причина и комментарий тоже", async () => {
    const id = "018f5a10-7c2a-7a11-8b01-000000000001";
    typeThenLoad(<ReportForm initialId={id} />, { reason: "fraud", comment: "Просит предоплату" });
    await click("Отправить жалобу");

    expect(await sentBody()).toMatchObject({
      reportable_type: "user",
      reportable_id: id,
      reason: "fraud",
      comment: "Просит предоплату",
    });
  });

  it("поиск", async () => {
    typeThenLoad(<SearchBar />, { q: "кондиционер" });
    await click("Найти услугу");

    expect(pushMock).toHaveBeenCalledWith("/dushanbe/konditsionery");
  });
});
