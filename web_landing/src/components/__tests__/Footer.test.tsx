import { renderToStaticMarkup } from "react-dom/server";
import { render, screen } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import CurrentYear from "@/components/CurrentYear";
import Footer from "@/components/Footer";

/**
 * Год в футере не должен запекаться в статику: после 1 января страница
 * продолжила бы показывать прошлый год (аудит W-L5).
 */
afterEach(() => {
  vi.useRealTimers();
});

describe("Footer: динамический год", () => {
  it("на сервере год не рендерится — в статике нет устаревшего года", () => {
    const html = renderToStaticMarkup(<CurrentYear />);
    expect(html).toBe("");

    const footerHtml = renderToStaticMarkup(<Footer />);
    expect(footerHtml).not.toMatch(/©\s*\d{4}/);
  });

  it("на клиенте показывает текущий год, а не запечённый", () => {
    vi.useFakeTimers();
    vi.setSystemTime(new Date("2027-01-05T09:00:00Z"));

    render(<Footer />);

    expect(screen.getByText(/©\s*2027 Profi TJ/)).toBeInTheDocument();
    expect(screen.queryByText(/©\s*2026 Profi TJ/)).not.toBeInTheDocument();
  });

  it("до 2027 года показывает 2027, а позже год идёт сам", () => {
    vi.useFakeTimers();
    vi.setSystemTime(new Date("2026-12-27T09:00:00Z"));
    const { unmount } = render(<Footer />);
    expect(screen.getByText("© 2027 Profi TJ. Душанбе · Таджикистан")).toBeInTheDocument();
    unmount();

    vi.setSystemTime(new Date("2028-06-01T09:00:00Z"));
    render(<Footer />);
    expect(screen.getByText("© 2028 Profi TJ. Душанбе · Таджикистан")).toBeInTheDocument();
  });
});
