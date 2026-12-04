import { render, screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import TruncationNotice from "@/components/TruncationNotice";

describe("TruncationNotice: усечение каталога видно пользователю", () => {
  it("показывает, сколько анкет показано и сколько всего", () => {
    render(
      <TruncationNotice
        truncation={{ shown: 400, total: 1000, loadedPages: 20, lastPage: 50 }}
      />,
    );

    const notice = screen.getByRole("status");
    expect(notice).toHaveTextContent("Показаны первые 400 из 1000 анкет");
  });
});
