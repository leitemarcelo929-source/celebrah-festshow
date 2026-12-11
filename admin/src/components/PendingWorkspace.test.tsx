import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import type { Session, SupabaseClient } from "@supabase/supabase-js";
import PendingWorkspace from "./PendingWorkspace";

describe("painel interno de adicionais de convidados", () => {
  const invoke = vi.fn();
  const signOut = vi.fn();
  const client = {
    functions: { invoke },
    auth: { signOut },
  } as unknown as SupabaseClient;
  const session = { user: { email: "staff@example.invalid" } } as Session;

  beforeEach(() => {
    vi.clearAllMocks();
  });

  it("mantém a tela de validação para conta sem autorização comercial", async () => {
    invoke.mockResolvedValue({ data: { error: "not_authorized" }, error: null });
    render(<PendingWorkspace client={client} session={session} />);
    expect(await screen.findByText("Estamos validando seu acesso")).toBeInTheDocument();
    expect(screen.queryByText("Adicionais de convidados")).not.toBeInTheDocument();
  });

  it("lista pedidos e ativa o bloco solicitado pela equipe", async () => {
    invoke.mockImplementation((_name: string, options: { body: { action: string } }) => {
      if (options.body.action === "list") {
        return Promise.resolve({ data: { authorized: true, requests: [{
          addon_id: "33333333-3333-4333-8333-333333333333",
          tenant_id: "11111111-1111-4111-8111-111111111111",
          event_id: "22222222-2222-4222-8222-222222222222",
          client_name: "Cliente Teste",
          event_title: "Aniversário Teste",
          block_size: 20,
          discount_percent: 0,
          calculated_price_cents: 4000,
          requested_at: "2026-12-11T12:00:00.000Z",
          requested_by_email: "cliente@example.invalid",
        }] }, error: null });
      }
      return Promise.resolve({ data: { activated: true }, error: null });
    });
    render(<PendingWorkspace client={client} session={session} />);
    expect(await screen.findByText("Aniversário Teste")).toBeInTheDocument();
    expect(screen.getByText("R$ 40,00")).toBeInTheDocument();
    fireEvent.click(screen.getByRole("button", { name: "Confirmar contratação e liberar vagas" }));
    await waitFor(() => expect(invoke).toHaveBeenCalledWith("manage-client-guest-addons", {
      body: {
        action: "activate",
        tenantId: "11111111-1111-4111-8111-111111111111",
        eventId: "22222222-2222-4222-8222-222222222222",
        addonId: "33333333-3333-4333-8333-333333333333",
      },
    }));
    expect(await screen.findByText(/Bloco de 20 convidados ativado/)).toBeInTheDocument();
  });
});
