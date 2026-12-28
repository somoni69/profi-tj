import { render, screen, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, beforeEach, expect, it, vi } from "vitest";
import SpecialistProfilePage from "@/app/specialists/[id]/page";
import { DEMO_SPECIALISTS } from "@/lib/demo-data";

const fetchMock = vi.fn();

beforeEach(() => {
  vi.stubEnv("NEXT_PUBLIC_API_URL", "");
  fetchMock.mockReset();
  fetchMock.mockResolvedValue(Response.json({ status: "submitted" }, { status: 201 }));
  vi.stubGlobal("fetch", fetchMock);
});

afterEach(() => {
  vi.unstubAllGlobals();
});

it("заявка с анкеты сообщает администратору, какого мастера выбрали", async () => {
  const master = DEMO_SPECIALISTS[0];
  render(await SpecialistProfilePage({ params: Promise.resolve({ id: master.id }) }));
  const form = within(screen.getByRole("form", { name: "Заявка на мастера" }));
  const user = userEvent.setup();

  await user.type(form.getByLabelText(/Что нужно/), "Течёт кран");
  const service = form.queryByLabelText(/Услуга/);
  if (service) await user.selectOptions(service, master.services[0].category_slug!);
  await user.type(form.getByLabelText(/Телефон/), "901234567");
  await user.click(form.getByRole("button", { name: "Отправить заявку" }));

  const body = JSON.parse(fetchMock.mock.calls[0][1].body);
  expect(body).toMatchObject({
    city_slug: master.city!.slug,
    category_slug: master.services[0].category_slug,
  });
  expect(body.description).toBe(
    `Течёт кран\n\nКлиент выбрал мастера: ${master.name}, анкета /specialists/${master.id}`,
  );
  for (const link of screen.getAllByRole("link", { name: "Оставить заявку" })) {
    expect(link).toHaveAttribute("href", "#request");
  }
});
