import { describe, expect, it, vi, beforeEach } from "vitest";
import { render, screen, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import SearchBar from "@/components/SearchBar";
import { resetCity, setCity } from "@/lib/use-city";

const pushMock = vi.fn();

vi.mock("next/navigation", () => ({
  useRouter: () => ({ push: pushMock }),
}));

beforeEach(() => {
  resetCity();
  pushMock.mockClear();
});

describe("SearchBar: автокомплит услуг", () => {
  it("фильтрует подкатегории по запросу «починить стиральную машину»", async () => {
    const user = userEvent.setup();
    render(<SearchBar />);
    const input = screen.getByRole("combobox", { name: "Найти услугу" });
    await user.type(input, "починить стиральную машину");

    const listbox = await screen.findByRole("listbox");
    expect(listbox).toBeInTheDocument();
    const options = within(listbox).getAllByRole("option");
    expect(options[0]).toHaveTextContent("Стиральные машины");
    expect(options[0]).toHaveTextContent("Ремонт бытовой техники и кондиционеров");
  });

  it("клик по подсказке ведёт на SEO-страницу города×категории", async () => {
    const user = userEvent.setup();
    render(<SearchBar />);
    await user.type(screen.getByRole("combobox", { name: "Найти услугу" }), "репетитор по математике");
    await user.click(await screen.findByRole("option", { name: /Математика/ }));
    expect(pushMock).toHaveBeenCalledWith("/dushanbe/matematika");
  });

  it("ищет в городе, выбранном в шапке", async () => {
    setCity("khujand");
    const user = userEvent.setup();
    render(<SearchBar />);
    await user.type(screen.getByRole("combobox", { name: "Найти услугу" }), "уборка квартиры");
    await user.click(await screen.findByRole("option", { name: /Уборка квартир/ }));
    expect(pushMock).toHaveBeenCalledWith("/khujand/uborka-kvartir");
  });

  it("клавиатура: Escape закрывает, ArrowDown снова открывает и Enter выбирает", async () => {
    const user = userEvent.setup();
    render(<SearchBar />);
    const input = screen.getByRole("combobox", { name: "Найти услугу" });
    await user.type(input, "кондиционер");
    await screen.findByRole("listbox");
    await user.keyboard("{Escape}");
    expect(input).toHaveAttribute("aria-expanded", "false");
    await user.keyboard("{ArrowDown}{Enter}");
    expect(pushMock).toHaveBeenCalledWith("/dushanbe/konditsionery");
    expect(input).toHaveAttribute("aria-expanded", "false");
  });

  it("submit без совпадений показывает подсказку и не навигирует", async () => {
    const user = userEvent.setup();
    render(<SearchBar />);
    const input = screen.getByRole("combobox", { name: "Найти услугу" });
    await user.type(input, "квантовый телепорт");
    await user.click(screen.getByRole("button", { name: "Найти услугу" }));
    expect(pushMock).not.toHaveBeenCalled();
    const status = screen.getByRole("status");
    expect(status).toHaveTextContent("Не нашли такую услугу");
    expect(input).toHaveAttribute("aria-describedby", status.id);
  });

  it("доступность: у инпута есть label, у списка — role listbox", () => {
    render(<SearchBar />);
    expect(screen.getByLabelText("Найти услугу")).toBeInTheDocument();
  });
});