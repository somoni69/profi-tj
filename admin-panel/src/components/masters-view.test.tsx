import { fireEvent, render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { loadDesk, resetDesk } from "@/lib/store";
import { MastersView } from "./masters-view";

const UUID = "018f5a10-7c2a-7a11-8b01-000000000001";
const key = (n: number) => `portfolio/${UUID}/${String(n).padStart(40, "a")}.jpg`;
const photo = (n: number) => ({ id: `f${n}`, url: `https://api.test/media/${key(n)}` });
const base = {
  id: "m1", name: "Далер", phone: "", city: "Душанбе", services: ["Сантехники"], experienceYears: 5,
  bio: "Чиню краны", status: "pending", reason: null, createdOn: "2026-12-28",
};
const confirm = vi.fn(() => false);

async function show(row: object) {
  vi.stubGlobal("fetch", vi.fn(async () => Response.json({
    data: {
      role: "moderator", stats: { ordersToday: 0, openReports: 0 },
      users: [], categories: [], orders: [], verifications: [], reports: [], leads: [], masters: [{ ...base, ...row }],
    },
  })));
  await loadDesk();
  return render(<MastersView />);
}

beforeEach(() => {
  confirm.mockClear();
  vi.stubGlobal("confirm", confirm);
});

afterEach(() => {
  vi.unstubAllGlobals();
  resetDesk();
});

describe("анкета мастера", () => {
  it("показывает аватар, цены, описание и опыт рядом с решением", async () => {
    await show({
      avatarUrl: `https://api.test/media/avatars/${UUID}/${"b".repeat(40)}.png`,
      portfolio: [photo(1)],
      prices: [
        { service: "Сантехники", from: "50.00", unit: "hour" },
        { service: "Электрики", from: null, unit: null },
        { service: "Маляры", from: "10.00", unit: "shift" },
      ],
    });

    expect(screen.getByRole("img", { name: "Аватар: Далер" })).toHaveProperty("src", `http://localhost:3000/api/media/avatars/${UUID}/${"b".repeat(40)}.png`);
    expect(screen.getByText("от 50.00 TJS в час")).toBeInTheDocument();
    expect(screen.getByText("Цена не указана")).toBeInTheDocument();
    expect(screen.getByText("от 10.00 TJS")).toBeInTheDocument();
    expect(screen.getByText("Чиню краны")).toBeInTheDocument();
    expect(screen.getByText("Опыт, лет: 5")).toBeInTheDocument();
    expect(screen.queryByText(/Анкета пустая/)).not.toBeInTheDocument();
  });

  it("ответ прежнего бэкенда показывает услуги и не говорит про фото", async () => {
    await show({});
    expect(screen.getByText("Сантехники")).toBeInTheDocument();
    expect(screen.queryByText("Нет")).not.toBeInTheDocument();
    expect(screen.queryByText(/Анкета пустая/)).not.toBeInTheDocument();
  });

  it("пустую анкету отмечает в строке и в подтверждении", async () => {
    await show({ services: [], prices: [], bio: " ", portfolio: [], avatarUrl: null });
    expect(screen.getByText("Анкета пустая: нет услуг, описания и фото работ")).toBeInTheDocument();
    await userEvent.click(screen.getByRole("button", { name: "Одобрить" }));
    expect(confirm).toHaveBeenCalledWith(expect.stringContaining("Анкета пустая: нет услуг, описания и фото работ."));
  });

  it("без ключа portfolio не утверждает, что фото нет", async () => {
    await show({ services: [], bio: "" });
    expect(screen.getByText("Анкета пустая: нет услуг и описания")).toBeInTheDocument();
  });

  it("без причины отказа не отклоняет и переводит фокус в поле", async () => {
    await show({});
    await userEvent.click(screen.getByRole("button", { name: "Отклонить" }));
    expect(screen.getByRole("alert")).toHaveTextContent("Напишите причину.");
    expect(screen.getByRole("textbox", { name: "Причина отказа" })).toHaveFocus();
    expect(confirm).not.toHaveBeenCalled();
  });

  it.each([{ bio: "Чиню" }, { services: ["Маляры"] }, { portfolio: [photo(1)] }])("анкета с %o не пустая", async (filled) => {
    await show({ services: [], prices: [], bio: "", portfolio: [], ...filled });
    expect(screen.queryByText(/Анкета пустая/)).not.toBeInTheDocument();
  });
});

describe("фото работ", () => {
  it("открывается крупно, листается и возвращает фокус", async () => {
    await show({ portfolio: [photo(1), photo(2)] });
    const thumb = screen.getByRole("button", { name: "Увеличить фото 2 из 2: Далер" });
    thumb.focus();
    await userEvent.keyboard("{Enter}");

    const dialog = screen.getByRole("dialog", { name: "Далер: фото 2 из 2" });
    expect(within(dialog).getByRole("img", { name: "Далер: работа 2, крупно" })).toHaveProperty("src", `http://localhost:3000/api/media/${key(2)}`);

    await userEvent.keyboard("{ArrowRight}");
    expect(within(dialog).getByRole("heading")).toHaveTextContent("Далер: фото 1 из 2");
    await userEvent.click(within(dialog).getByRole("button", { name: "Предыдущее фото" }));
    expect(within(dialog).getByRole("heading")).toHaveTextContent("Далер: фото 2 из 2");

    await userEvent.click(within(dialog).getByRole("button", { name: "Закрыть" }));
    expect(screen.queryByRole("dialog")).not.toBeInTheDocument();
    expect(thumb).toHaveFocus();
  });

  it("сразу показывает четыре, остальные — в просмотре", async () => {
    await show({ portfolio: [1, 2, 3, 4, 5, 6].map(photo) });
    expect(screen.getAllByRole("button", { name: /Увеличить фото/ })).toHaveLength(4);
    const more = screen.getByRole("button", { name: "Ещё фото: 2" });
    await userEvent.click(more);
    const dialog = screen.getByRole("dialog", { name: "Далер: фото 5 из 6" });
    fireEvent.click(dialog);
    expect(screen.queryByRole("dialog")).not.toBeInTheDocument();
    expect(more).toHaveFocus();
  });

  it("битые картинки заменяет подписью", async () => {
    await show({
      avatarUrl: `https://api.test/media/avatars/${UUID}/${"b".repeat(40)}.png`,
      portfolio: [photo(1), { id: "x", url: "https://evil.test/pixel.gif" }],
    });
    // Чужой адрес не запрашиваем вовсе.
    expect(screen.getAllByText(/Не откры/)).toHaveLength(1);

    fireEvent.error(screen.getByRole("img", { name: "Далер: работа 1" }));
    fireEvent.error(screen.getByRole("img", { name: "Аватар: Далер" }));
    await waitFor(() => expect(screen.getAllByText(/Не откры/)).toHaveLength(2));
    expect(screen.queryByRole("img")).not.toBeInTheDocument();
    expect(screen.getByText("Д")).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Одобрить" })).toBeEnabled();
  });

  it("битое фото в просмотре не ломает листание", async () => {
    await show({ portfolio: [photo(1), photo(2)] });
    await userEvent.click(screen.getByRole("button", { name: /Увеличить фото 1/ }));
    fireEvent.error(screen.getByRole("img", { name: "Далер: работа 1, крупно" }));
    expect(screen.getByText("Фото не открылось.")).toBeInTheDocument();
    await userEvent.click(screen.getByRole("button", { name: "Следующее фото" }));
    expect(screen.getByRole("img", { name: "Далер: работа 2, крупно" })).toBeInTheDocument();
  });
});
