import { render, screen, within } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import MasterPlans from "@/components/MasterPlans";

describe("MasterPlans", () => {
  it("показывает три пакета с ценой и числом откликов", () => {
    render(<MasterPlans />);
    const plans = screen.getAllByRole("listitem");

    expect(plans).toHaveLength(3);
    for (const [index, name, price, responses] of [
      [0, "Усто", "100", "10 откликов"],
      [1, "Усто+", "150", "15 откликов"],
      [2, "Усто Про", "250", "30 откликов"],
    ] as const) {
      expect(within(plans[index]).getByRole("heading")).toHaveTextContent(name);
      expect(plans[index]).toHaveTextContent(price);
      expect(plans[index]).toHaveTextContent(responses);
    }
  });

  it("у компаний цена договорная", () => {
    render(<MasterPlans />);
    expect(screen.getByText(/Цена договорная/)).toBeInTheDocument();
  });
});
