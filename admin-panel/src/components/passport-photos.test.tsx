import { fireEvent, render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, describe, expect, it, vi } from "vitest";
import { PassportPhotos } from "./passport-photos";

afterEach(() => vi.unstubAllGlobals());

describe("PassportPhotos", () => {
  it("грузит фото только по нажатию и сообщает, когда увидели оба", async () => {
    const mock = vi.fn(async () =>
      Response.json({ data: { front: "https://kyc.test/a", selfie: "https://kyc.test/b", expires_in: 300 } }),
    );
    vi.stubGlobal("fetch", mock);
    const onSeen = vi.fn();
    render(<PassportPhotos id="v1" name="Фаррух" onSeen={onSeen} />);
    expect(mock).not.toHaveBeenCalled();

    await userEvent.click(screen.getByRole("button", { name: "Показать фото: Фаррух" }));

    fireEvent.load(await screen.findByAltText("Паспорт"));
    expect(onSeen).not.toHaveBeenCalled();
    fireEvent.load(screen.getByAltText("Селфи с паспортом"));
    expect(onSeen).toHaveBeenCalledTimes(1);
  });

  it("честно пишет, что фото недоступно", async () => {
    vi.stubGlobal("fetch", vi.fn(async () => Response.json({ data: { front: null, selfie: null, expires_in: 300 } })));
    render(<PassportPhotos id="v1" name="Фаррух" />);

    await userEvent.click(screen.getByRole("button", { name: /Показать фото/ }));

    expect(await screen.findByText("Паспорт: фото недоступно.")).toBeInTheDocument();
  });
});
