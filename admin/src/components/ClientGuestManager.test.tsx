import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import type { SupabaseClient } from "@supabase/supabase-js";
import ClientGuestManager from "./ClientGuestManager";

const entitlement = {
  base_limit: 100, bonus_limit: 20, additional_limit: 0, total_limit: 120,
  registered_guests: 1, remaining_guests: 119, base_price_cents: 20000,
  price_30_cents: 6000, price_50_cents: 8500, price_100_cents: 14000,
  pending_addons: 0,
};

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
      if (options.body.action === "list") return Promise.resolve({ data: { guests: [guest], entitlement }, error: null });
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
      if (options.body.action === "list") return Promise.resolve({ data: { guests: [], entitlement: { ...entitlement, registered_guests: 0, remaining_guests: 120 } }, error: null });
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

  it("mostra os blocos adicionais e registra uma solicitação sem liberar o limite", async () => {
    invoke.mockImplementation((name: string, options: { body: { action: string } }) => {
      if (options.body.action === "list") {
        return Promise.resolve({ data: {
          guests: [guest],
          entitlement: { ...entitlement, registered_guests: 120, remaining_guests: 0 },
        }, error: null });
      }
      if (options.body.action === "request_addon") {
        return Promise.resolve({ data: { addon: { block_size: 30, status: "requested" } }, error: null });
      }
      return Promise.resolve({ data: { guest }, error: null });
    });
    render(<ClientGuestManager client={client} eventId="22222222-2222-4222-8222-222222222222" onChanged={onChanged} />);
    expect(await screen.findByText("Limite de convidados atingido")).toBeInTheDocument();
    fireEvent.click(screen.getByRole("button", { name: /Solicitar \+30/ }));
    await waitFor(() => expect(invoke).toHaveBeenCalledWith("client-portal-guests", expect.objectContaining({
      body: { action: "request_addon", eventId: "22222222-2222-4222-8222-222222222222", blockSize: 30 },
    })));
    expect(await screen.findByText(/A equipe CELEBRAH confirmará a contratação/)).toBeInTheDocument();
  });

  it("permite solicitar uma quantidade personalizada acima de 100 com 30% de desconto", async () => {
    invoke.mockImplementation((name: string, options: { body: { action: string; blockSize?: number } }) => {
      if (options.body.action === "list") {
        return Promise.resolve({ data: {
          guests: [guest],
          entitlement: { ...entitlement, registered_guests: 120, remaining_guests: 0 },
        }, error: null });
      }
      if (options.body.action === "request_addon") {
        return Promise.resolve({ data: { addon: { block_size: options.body.blockSize, status: "requested" } }, error: null });
      }
      return Promise.resolve({ data: { guest }, error: null });
    });
    render(<ClientGuestManager client={client} eventId="22222222-2222-4222-8222-222222222222" onChanged={onChanged} />);
    expect(await screen.findByText("Limite de convidados atingido")).toBeInTheDocument();
    fireEvent.change(screen.getByRole("spinbutton", { name: /Outra quantidade/ }), { target: { value: "500" } });
    expect(screen.getByRole("button", { name: /Solicitar \+500 · R\$.*700,00/ })).toBeInTheDocument();
    fireEvent.click(screen.getByRole("button", { name: /Solicitar \+500/ }));
    await waitFor(() => expect(invoke).toHaveBeenCalledWith("client-portal-guests", expect.objectContaining({
      body: { action: "request_addon", eventId: "22222222-2222-4222-8222-222222222222", blockSize: 500 },
    })));
  });

  it("ordena alfabeticamente e filtra convidados pela situação do RSVP", async () => {
    const bruno = { ...guest, guest_id: "33333333-3333-4333-8333-333333333333", full_name: "Bruno", rsvp: "confirmed", invitation_sent_at: "2026-12-12T12:00:00.000Z" };
    invoke.mockImplementation((name: string, options: { body: { action: string } }) => {
      if (options.body.action === "list") return Promise.resolve({ data: { guests: [bruno, guest], entitlement }, error: null });
      return Promise.resolve({ data: { guest }, error: null });
    });
    render(<ClientGuestManager client={client} eventId="22222222-2222-4222-8222-222222222222" onChanged={onChanged} />);
    expect(await screen.findByText("Ana Convidada")).toBeInTheDocument();
    const names = screen.getAllByText(/Ana Convidada|Bruno/).map(node => node.textContent);
    expect(names).toEqual(["Ana Convidada", "Bruno"]);
    fireEvent.change(screen.getByLabelText("Filtrar por confirmação"), { target: { value: "confirmed" } });
    expect(screen.getByText("Bruno")).toBeInTheDocument();
    expect(screen.queryByText("Ana Convidada")).not.toBeInTheDocument();
    fireEvent.change(screen.getByLabelText("Filtrar por confirmação"), { target: { value: "all" } });
    fireEvent.change(screen.getByLabelText("Filtrar por envio"), { target: { value: "sent" } });
    expect(screen.getByText("Bruno")).toBeInTheDocument();
    expect(screen.queryByText("Ana Convidada")).not.toBeInTheDocument();
    fireEvent.change(screen.getByLabelText("Filtrar por envio"), { target: { value: "not_sent" } });
    expect(screen.getByText("Ana Convidada")).toBeInTheDocument();
    expect(screen.queryByText("Bruno")).not.toBeInTheDocument();
  });

  it("registra o envio manual do convite e atualiza o status exibido", async () => {
    let sent = false;
    invoke.mockImplementation((name: string, options: { body: { action: string } }) => {
      if (options.body.action === "list") {
        return Promise.resolve({ data: { guests: [sent ? { ...guest, invitation_sent_at: "2026-12-12T12:00:00.000Z" } : guest], entitlement }, error: null });
      }
      if (options.body.action === "mark_invitation_sent") {
        sent = true;
        return Promise.resolve({ data: { invitation_sent_at: "2026-12-12T12:00:00.000Z" }, error: null });
      }
      return Promise.resolve({ data: { guest }, error: null });
    });
    render(<ClientGuestManager client={client} eventId="22222222-2222-4222-8222-222222222222" onChanged={onChanged} />);
    expect(await screen.findByText("Convite ainda não marcado como enviado")).toBeInTheDocument();
    fireEvent.click(screen.getByRole("button", { name: "Registrar envio" }));
    await waitFor(() => expect(invoke).toHaveBeenCalledWith("client-portal-guests", expect.objectContaining({
      body: { action: "mark_invitation_sent", eventId: "22222222-2222-4222-8222-222222222222", guestId: guest.guest_id },
    })));
    expect(await screen.findByText(/Envio registrado:/)).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Registrar reenvio" })).toBeInTheDocument();
  });

  it("prepara lembrete individual no WhatsApp somente para RSVP pendente", async () => {
    const open = vi.spyOn(window, "open").mockImplementation(() => null);
    render(<ClientGuestManager client={client} eventId="22222222-2222-4222-8222-222222222222"
      eventTitle="Festa da Ana" eventStartsAt="2027-03-10T18:00:00.000Z" onChanged={onChanged} />);
    expect(await screen.findByText("Ana Convidada")).toBeInTheDocument();
    fireEvent.click(screen.getByRole("button", { name: "Preparar lembrete no WhatsApp" }));
    expect(open).toHaveBeenCalledOnce();
    const [url] = open.mock.calls[0];
    expect(url).toContain("https://wa.me/5521999990000?text=");
    expect(decodeURIComponent(String(url))).toContain("Festa da Ana");
    expect(decodeURIComponent(String(url))).toContain("confirme sua presença pelo convite que recebeu");
    open.mockRestore();
  });

  it("confirma exclusão e atualiza a lista", async () => {
    invoke.mockImplementation((name: string, options: { body: { action: string } }) => {
      if (options.body.action === "list") return Promise.resolve({ data: { guests: [guest], entitlement }, error: null });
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

  it("exporta somente os convidados filtrados em CSV UTF-8 e ordem alfabética", async () => {
    const bruno = { ...guest, guest_id: "33333333-3333-4333-8333-333333333333", full_name: "Bruno", rsvp: "confirmed", invitation_sent_at: "2026-12-12T12:00:00.000Z" };
    let exportedBlob: Blob | null = null;
    const createObjectURL = vi.fn((blob: Blob) => { exportedBlob = blob; return "blob:celebrah-test"; });
    const revokeObjectURL = vi.fn();
    vi.stubGlobal("URL", { createObjectURL, revokeObjectURL });
    vi.stubGlobal("Blob", class {
      private parts: BlobPart[];
      type: string;
      constructor(parts: BlobPart[], options?: BlobPropertyBag) {
        this.parts = parts;
        this.type = options?.type ?? "";
      }
      async text() {
        return this.parts.map((part) => typeof part === "string" ? part : "").join("");
      }
    });
    const click = vi.spyOn(HTMLAnchorElement.prototype, "click").mockImplementation(() => {});
    invoke.mockImplementation((name: string, options: { body: { action: string } }) => {
      if (options.body.action === "list") return Promise.resolve({ data: { guests: [bruno, guest], entitlement }, error: null });
      return Promise.resolve({ data: { guest }, error: null });
    });

    try {
      render(<ClientGuestManager client={client} eventId="22222222-2222-4222-8222-222222222222" onChanged={onChanged} />);
      expect(await screen.findByText("Ana Convidada")).toBeInTheDocument();
      fireEvent.change(screen.getByLabelText("Filtrar por confirmação"), { target: { value: "confirmed" } });
      fireEvent.click(screen.getByRole("button", { name: /Exportar lista CSV/ }));

      expect(createObjectURL).toHaveBeenCalledOnce();
      expect(click).toHaveBeenCalledOnce();
      expect(exportedBlob).not.toBeNull();
      const csv = await exportedBlob!.text();
      expect(csv.charCodeAt(0)).toBe(0xFEFF);
      expect(csv).toContain('"Nome";"Telefone";"E-mail";"RSVP";"Envio do convite";"Enviado em"');
      expect(csv).toContain('"Bruno"');
      expect(csv).toContain('"Confirmado"');
      expect(csv).not.toContain('"Ana Convidada"');
      expect(revokeObjectURL).toHaveBeenCalledWith("blob:celebrah-test");
    } finally {
      click.mockRestore();
      vi.unstubAllGlobals();
    }
  });

});
