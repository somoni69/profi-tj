import { render, screen } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import Reveal from "@/components/Reveal";

function stubMatchMedia(matches: boolean) {
  vi.stubGlobal(
    "matchMedia",
    vi.fn((query: string) => ({
      matches: query.includes("prefers-reduced-motion") ? matches : false,
      media: query,
      addEventListener: () => undefined,
      removeEventListener: () => undefined,
      addListener: () => undefined,
      removeListener: () => undefined,
      onchange: null,
      dispatchEvent: () => false,
    })),
  );
}

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("Reveal", () => {
  it("при prefers-reduced-motion показывает блок сразу, без скрытия", () => {
    stubMatchMedia(true);

    const { container } = render(<Reveal>Контент</Reveal>);
    const wrapper = container.firstElementChild as HTMLElement;

    expect(screen.getByText("Контент")).toBeTruthy();
    expect(wrapper.className).not.toContain("reveal-hidden");
    expect(wrapper.className).toContain("reveal-shown");
  });

  it("без IntersectionObserver блок остаётся видимым, а не роняет страницу", () => {
    stubMatchMedia(false);
    // jsdom не реализует IntersectionObserver — так же, как старый браузер.
    expect(typeof IntersectionObserver).toBe("undefined");

    const { container } = render(<Reveal>Контент</Reveal>);
    const wrapper = container.firstElementChild as HTMLElement;

    expect(screen.getByText("Контент")).toBeTruthy();
    expect(wrapper.className).not.toContain("reveal-hidden");
  });

  it("до гидратации (SSR) содержимое видимо", () => {
    stubMatchMedia(false);
    const { container } = render(<Reveal>Контент</Reveal>);
    expect((container.firstElementChild as HTMLElement).className).not.toContain("reveal-hidden");
  });

  it("задержка попадает в transition-delay", () => {
    stubMatchMedia(true);
    const { container } = render(<Reveal delay={120}>Контент</Reveal>);
    expect((container.firstElementChild as HTMLElement).style.transitionDelay).toBe("120ms");
  });
});
