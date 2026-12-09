import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import type { SupabaseClient } from "@supabase/supabase-js";
import PasswordUpdatePage from "./PasswordUpdatePage";

describe("atualização de senha após recuperação", () => {
  const updateUser = vi.fn();
  const signOut = vi.fn();
  const client = { auth: { updateUser, signOut } } as unknown as SupabaseClient;

  beforeEach(() => {
    vi.clearAllMocks();
    updateUser.mockResolvedValue({ error: null });
    signOut.mockResolvedValue({ error: null });
  });

  it("atualiza a senha e permite encerrar a sessão de recuperação", async () => {
    render(<PasswordUpdatePage client={client} />);
    fireEvent.change(screen.getByLabelText("Nova senha"), { target: { value: "NovaSenha123" } });
    fireEvent.change(screen.getByLabelText("Confirme a nova senha"), { target: { value: "NovaSenha123" } });
    fireEvent.click(screen.getByRole("button", { name: "Atualizar senha" }));

    await waitFor(() => expect(updateUser).toHaveBeenCalledWith({ password: "NovaSenha123" }));
    expect(screen.getByText(/Senha atualizada com sucesso/)).toBeInTheDocument();
    fireEvent.click(screen.getByRole("button", { name: "Sair e voltar ao acesso" }));
    await waitFor(() => expect(signOut).toHaveBeenCalled());
  });
});
