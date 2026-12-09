import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import type { SupabaseClient } from "@supabase/supabase-js";
import AuthPage from "./AuthPage";

vi.mock("../lib/supabase", () => ({ turnstileSiteKey: "test-public-site-key" }));
vi.mock("./TurnstileChallenge", () => ({
  default: ({ onToken }: { onToken: (token: string) => void }) => (
    <button type="button" onClick={() => onToken("test-captcha-token")}>Concluir verificação de teste</button>
  )
}));

describe("fluxos Auth com CAPTCHA obrigatório", () => {
  const auth = {
    signInWithPassword: vi.fn(),
    signUp: vi.fn(),
    resetPasswordForEmail: vi.fn()
  };
  const client = { auth } as unknown as SupabaseClient;

  beforeEach(() => {
    vi.clearAllMocks();
    auth.signInWithPassword.mockResolvedValue({ error: null });
    auth.signUp.mockResolvedValue({ error: null });
    auth.resetPasswordForEmail.mockResolvedValue({ error: null });
  });

  it("envia o token CAPTCHA junto com o cadastro", async () => {
    render(<AuthPage client={client} configured />);
    fireEvent.click(screen.getByRole("button", { name: "Criar conta" }));
    fireEvent.change(screen.getByLabelText("E-mail"), { target: { value: "cliente@example.com" } });
    fireEvent.change(screen.getByLabelText("Senha"), { target: { value: "SenhaSegura123" } });
    fireEvent.change(screen.getByLabelText("Confirme a senha"), { target: { value: "SenhaSegura123" } });
    fireEvent.click(screen.getByRole("button", { name: "Concluir verificação de teste" }));
    fireEvent.click(screen.getByRole("button", { name: "Criar conta" }));

    await waitFor(() => expect(auth.signUp).toHaveBeenCalledWith({
      email: "cliente@example.com",
      password: "SenhaSegura123",
      options: expect.objectContaining({ captchaToken: "test-captcha-token" })
    }));
  });

  it("envia o token CAPTCHA junto ao login", async () => {
    render(<AuthPage client={client} configured />);
    fireEvent.change(screen.getByLabelText("E-mail"), { target: { value: "cliente@example.com" } });
    fireEvent.change(screen.getByLabelText("Senha"), { target: { value: "SenhaSegura123" } });
    fireEvent.click(screen.getByRole("button", { name: "Concluir verificação de teste" }));
    fireEvent.click(screen.getByRole("button", { name: "Entrar" }));

    await waitFor(() => expect(auth.signInWithPassword).toHaveBeenCalledWith({
      email: "cliente@example.com",
      password: "SenhaSegura123",
      options: { captchaToken: "test-captcha-token" }
    }));
  });

  it("envia o token CAPTCHA junto à recuperação de senha", async () => {
    render(<AuthPage client={client} configured />);
    fireEvent.click(screen.getByRole("button", { name: "Esqueci minha senha" }));
    fireEvent.change(screen.getByLabelText("E-mail"), { target: { value: "cliente@example.com" } });
    fireEvent.click(screen.getByRole("button", { name: "Concluir verificação de teste" }));
    fireEvent.click(screen.getByRole("button", { name: "Enviar instruções" }));

    await waitFor(() => expect(auth.resetPasswordForEmail).toHaveBeenCalledWith(
      "cliente@example.com",
      expect.objectContaining({ captchaToken: "test-captcha-token" })
    ));
  });
});
