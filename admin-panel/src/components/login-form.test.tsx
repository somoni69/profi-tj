import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, describe, expect, it, vi } from "vitest";
import { LoginForm } from "./login-form";

vi.mock("next/navigation", () => ({
  useRouter: () => ({ replace: vi.fn() }),
}));

function stubFetch(login: () => Response) {
  const fetchMock = vi.fn(async (_input: RequestInfo | URL, init?: RequestInit) =>
    (init?.method ?? "GET") === "GET" ? Response.json({}, { status: 401 }) : login(),
  );
  vi.stubGlobal("fetch", fetchMock);
  return fetchMock;
}

async function signIn() {
  const user = userEvent.setup();
  render(<LoginForm />);
  await user.type(screen.getByLabelText("Логин"), "operator");
  await user.type(screen.getByLabelText("Пароль"), "test-password{Enter}");
}

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("LoginForm", () => {
  it("сообщает о сбое сети", async () => {
    stubFetch(() => {
      throw new TypeError("offline");
    });
    await signIn();

    expect(await screen.findByRole("alert")).toHaveTextContent("Нет связи с сервером");
  });

  it("показывает отказ сервера и не хранит пароль в браузере", async () => {
    const fetchMock = stubFetch(() => Response.json({ message: "Неверный логин или пароль." }, { status: 422 }));
    await signIn();

    expect(await screen.findByRole("alert")).toHaveTextContent("Неверный логин или пароль");
    expect(screen.getByLabelText("Пароль")).toHaveAttribute("type", "password");
    expect(window.sessionStorage.length).toBe(0);
    expect(window.localStorage.length).toBe(0);
    expect(fetchMock).toHaveBeenCalledWith(
      "/api/session/login",
      expect.objectContaining({ body: JSON.stringify({ login: "operator", password: "test-password" }) }),
    );
  });
});
