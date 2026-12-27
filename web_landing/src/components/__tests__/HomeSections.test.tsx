import { render, screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import RequestTalk from "@/components/RequestTalk";

describe("RequestTalk", () => {
  it("прямо говорит, что пример вымышленный", () => {
    render(<RequestTalk />);

    expect(screen.getByText(/имя и цена вымышлены/)).toBeInTheDocument();
  });
});
