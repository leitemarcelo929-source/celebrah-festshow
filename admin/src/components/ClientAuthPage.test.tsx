import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import type { SupabaseClient } from "@supabase/supabase-js";
import ClientAuthPage from "./ClientAuthPage";

vi.mock("../lib/supabase", () => ({ turnstileSiteKey: "test-public-site-key" }));
vi.mock("./TurnstileChallenge", () => ({
  default: ({ onToken }: { onToken: (token: string) => void }) => (
    <button type="button" onClick={() => onToken("test-captcha-token")}>Concluir verificação de teste</button>
  )
}));

describe("autenticação individual do contratante", () => {
  const auth = {
    signInWithPassword: vi.fn(),
    signUp: vi.fn(),
    resetPasswordForEmail: vi.fn(),
  };
  const client = { auth } as unknown as SupabaseClient;

  beforeEach(() => {
    vi.clearAllMocks();
    auth.signInWithPassword.mockResolvedValue({ error: null });
    auth.signUp.mockResolvedValue({ error: null });
    auth.resetPasswordForEmail.mockResolvedValue({ error: null });
    window.history.replaceState({}, "", "/client/accept?token=" + "a".repeat(64));
  });

  it("envia CAPTCHA no login do contratante", async () => {
    render(<ClientAuthPage client={client} configured tokenPresent />);
    fireEvent.change(screen.getByLabelText("E-mail"), { target: { value: "cliente@example.com" } });
    fireEvent.change(screen.getByLabelText("Senha"), { target: { value: "SenhaSegura123" } });
    fireEvent.click(screen.getByRole("button", { name: "Concluir verificação de teste" }));
    fireEvent.click(screen.getByRole("button", { name: "Entrar" }));
    await waitFor(() => expect(auth.signInWithPassword).toHaveBeenCalledWith({
      email: "cliente@example.com",
      password: "SenhaSegura123",
      options: { captchaToken: "test-captcha-token" },
    }));
  });

  it("envia CAPTCHA e preserva o link individual na confirmação do cadastro", async () => {
    render(<ClientAuthPage client={client} configured tokenPresent />);
    fireEvent.click(screen.getByRole("button", { name: "Criar conta" }));
    fireEvent.change(screen.getByLabelText("E-mail"), { target: { value: "cliente@example.com" } });
    fireEvent.change(screen.getByLabelText("Senha"), { target: { value: "SenhaSegura123" } });
    fireEvent.change(screen.getByLabelText("Confirme a senha"), { target: { value: "SenhaSegura123" } });
    fireEvent.click(screen.getByRole("button", { name: "Concluir verificação de teste" }));
    fireEvent.click(screen.getByRole("button", { name: "Criar conta" }));
    await waitFor(() => expect(auth.signUp).toHaveBeenCalledWith({
      email: "cliente@example.com",
      password: "SenhaSegura123",
      options: expect.objectContaining({
        captchaToken: "test-captcha-token",
        emailRedirectTo: window.location.href,
      }),
    }));
  });

  it("usa mensagem neutra na recuperação de senha e exige CAPTCHA", async () => {
    render(<ClientAuthPage client={client} configured tokenPresent={false} />);
    fireEvent.click(screen.getByRole("button", { name: "Esqueci minha senha" }));
    fireEvent.change(screen.getByLabelText("E-mail"), { target: { value: "cliente@example.com" } });
    fireEvent.click(screen.getByRole("button", { name: "Concluir verificação de teste" }));
    fireEvent.click(screen.getByRole("button", { name: "Enviar instruções" }));
    await waitFor(() => expect(auth.resetPasswordForEmail).toHaveBeenCalledWith(
      "cliente@example.com",
      expect.objectContaining({ captchaToken: "test-captcha-token", redirectTo: expect.stringContaining("/client") }),
    ));
    expect(screen.getByRole("status")).toHaveTextContent(/Se existir uma conta/);
  });

  it("não permite cadastro sem a configuração de Auth e CAPTCHA", () => {
    render(<ClientAuthPage client={null} configured={false} tokenPresent />);
    expect(screen.getByRole("button", { name: "Entrar" })).toBeDisabled();
    expect(screen.getByText(/Integração em preparação/)).toBeInTheDocument();
  });
});
