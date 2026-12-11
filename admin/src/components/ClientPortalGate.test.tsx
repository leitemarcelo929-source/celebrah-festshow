import { render, screen, waitFor } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import type { SupabaseClient } from "@supabase/supabase-js";
import ClientPortalGate from "./ClientPortalGate";

vi.mock("./ClientAuthPage", () => ({
  default: () => <div>CLIENT_AUTH_FORM</div>,
}));
vi.mock("./ClientEventHome", () => ({
  default: ({ notice }: { notice?: string }) => <div>CLIENT_EVENT_HOME {notice}</div>,
}));
vi.mock("./PasswordUpdatePage", () => ({
  default: () => <div>PASSWORD_UPDATE_FORM</div>,
}));

describe("autorização após autenticação do contratante", () => {
  const session = {
    access_token: "test-access-token",
    token_type: "bearer",
    expires_in: 3600,
    refresh_token: "test-refresh-token",
    user: { id: "11111111-1111-4111-8111-111111111111", email: "cliente@example.com" },
  };
  const unsubscribe = vi.fn();
  const onAuthStateChange = vi.fn();
  const getSession = vi.fn();
  const signOut = vi.fn();
  const invoke = vi.fn();
  const client = {
    auth: { onAuthStateChange, getSession, signOut },
    functions: { invoke },
  } as unknown as SupabaseClient;

  beforeEach(() => {
    vi.clearAllMocks();
    onAuthStateChange.mockReturnValue({ data: { subscription: { unsubscribe } } });
    getSession.mockResolvedValue({ data: { session } });
    invoke.mockResolvedValue({ data: { accepted: true, eventId: "22222222-2222-4222-8222-222222222222" }, error: null });
    window.history.replaceState({}, "", "/client/accept?token=" + "b".repeat(64));
  });

  it("aceita o convite somente após autenticar e remove o token da barra de endereço", async () => {
    render(<ClientPortalGate client={client} configured />);
    await waitFor(() => expect(invoke).toHaveBeenCalledWith("accept-client-portal-invite", {
      body: { token: "b".repeat(64) },
    }));
    expect(await screen.findByText(/CLIENT_EVENT_HOME/)).toBeInTheDocument();
    expect(window.location.pathname).toBe("/client");
    expect(window.location.search).toBe("");
  });

  it("não chama o endpoint sem uma sessão autenticada", async () => {
    getSession.mockResolvedValue({ data: { session: null } });
    render(<ClientPortalGate client={client} configured />);
    expect(await screen.findByText("CLIENT_AUTH_FORM")).toBeInTheDocument();
    expect(invoke).not.toHaveBeenCalled();
  });

  it("não revela acesso quando o convite é rejeitado", async () => {
    invoke.mockResolvedValue({ data: null, error: new Error("invalid") });
    render(<ClientPortalGate client={client} configured />);
    expect(await screen.findByRole("alert")).toHaveTextContent(/não foi possível confirmar este convite/i);
    expect(screen.queryByRole("heading", { name: "Acesso confirmado" })).not.toBeInTheDocument();
  });
});
