import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import type { SupabaseClient } from "@supabase/supabase-js";
import ClientGuestManager from "./ClientGuestManager";

const guest = {
  guest_id: "11111111-1111-4111-8111-111111111111",
  full_name: "Ana Convidada",
  phone: "(21) 99999-0000",
  email: "ana@example.invalid",
  rsvp: "pending",
  responded_at: null,
  created_at: "2026-12-11T12:00:00.000Z",
  updated_at: "2026-12-11T12:00:00.000Z",
};

describe("gerenciamento de convidados pelo contratante", () => {
  const invoke = vi.fn();
  const client = { functions: { invoke } } as unknown as SupabaseClient;
  const onChanged = vi.fn();

  beforeEach(() => {
    vi.clearAllMocks();
    invoke.mockImplementation((name: string, options: { body: { action: string } }) => {
      if (options.body.action === "list") return Promise.resolve({ data: { guests: [guest] }, error: null });
      if (options.body.action === "update") return Promise.resolve({ data: { guest: { ...guest, full_name: "Ana Atualizada" } }, error: null });
      if (options.body.action === "delete") return Promise.resolve({ data: { deleted: true }, error: null });
      return Promise.resolve({ data: { guest }, error: null });
    });
    vi.spyOn(window, "confirm").mockReturnValue(true);
  });

  it("lista RSVP como somente leitura e permite editar contatos", async () => {
    render(<ClientGuestManager client={client} eventId="22222222-2222-4222-8222-222222222222" onChanged={onChanged} />);
    expect(await screen.findByText("Ana Convidada")).toBeInTheDocument();
    expect(screen.getByText("Pendente")).toBeInTheDocument();
    expect(screen.queryByLabelText("RSVP")).not.toBeInTheDocument();
    fireEvent.click(screen.getByRole("button", { name: "Editar" }));
    fireEvent.change(screen.getByLabelText("Nome completo"), { target: { value: "Ana Atualizada" } });
    fireEvent.click(screen.getByRole("button", { name: "Salvar alterações" }));
    await waitFor(() => expect(invoke).toHaveBeenCalledWith("client-portal-guests", expect.objectContaining({
      body: expect.objectContaining({ action: "update", fullName: "Ana Atualizada" }),
    })));
    expect(onChanged).toHaveBeenCalled();
  });

  it("cadastra convidado sem permitir escolher RSVP", async () => {
    invoke.mockImplementation((name: string, options: { body: { action: string } }) => {
      if (options.body.action === "list") return Promise.resolve({ data: { guests: [] }, error: null });
      return Promise.resolve({ data: { guest: { ...guest, full_name: "Bruno Novo" } }, error: null });
    });
    render(<ClientGuestManager client={client} eventId="22222222-2222-4222-8222-222222222222" onChanged={onChanged} />);
    fireEvent.change(await screen.findByLabelText("Nome completo"), { target: { value: "Bruno Novo" } });
    fireEvent.change(screen.getByLabelText("Telefone"), { target: { value: "(21) 98888-0000" } });
    fireEvent.click(screen.getByRole("button", { name: "Adicionar à lista" }));
    await waitFor(() => expect(invoke).toHaveBeenCalledWith("client-portal-guests", expect.objectContaining({
      body: expect.objectContaining({ action: "create", fullName: "Bruno Novo" }),
    })));
    expect(screen.getByText("Convidado adicionado.")).toBeInTheDocument();
  });

  it("confirma exclusão e atualiza a lista", async () => {
    invoke.mockImplementation((name: string, options: { body: { action: string } }) => {
      if (options.body.action === "list") return Promise.resolve({ data: { guests: [guest] }, error: null });
      return Promise.resolve({ data: { deleted: true }, error: null });
    });
    render(<ClientGuestManager client={client} eventId="22222222-2222-4222-8222-222222222222" onChanged={onChanged} />);
    expect(await screen.findByText("Ana Convidada")).toBeInTheDocument();
    fireEvent.click(screen.getByRole("button", { name: "Excluir" }));
    await waitFor(() => expect(invoke).toHaveBeenCalledWith("client-portal-guests", expect.objectContaining({
      body: expect.objectContaining({ action: "delete", guestId: guest.guest_id }),
    })));
    expect(window.confirm).toHaveBeenCalled();
    expect(onChanged).toHaveBeenCalled();
  });
});
