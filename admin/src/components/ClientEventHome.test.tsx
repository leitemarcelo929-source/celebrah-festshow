import { render, screen, fireEvent, waitFor } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import type { SupabaseClient } from "@supabase/supabase-js";
import ClientEventHome from "./ClientEventHome";

vi.mock("./ClientGuestManager", () => ({ default: () => <div>GUEST_MANAGER</div> }));

const eventOne = {
  event_id: "11111111-1111-4111-8111-111111111111",
  title: "Aniversário do João",
  event_type: "Aniversário infantil",
  theme: "Minecraft",
  starts_at: "2027-03-10T18:00:00.000Z",
  ends_at: null,
  venue_name: "Salão de festas",
  venue_address: "Rua Exemplo, 100",
  venue_maps_url: "https://maps.example.invalid/event",
  status: "published",
  client_name: "Cliente Um",
  total_guests: 20,
  confirmed_guests: 12,
  declined_guests: 2,
  maybe_guests: 1,
  pending_guests: 5,
};
const eventTwo = { ...eventOne, event_id: "22222222-2222-4222-8222-222222222222", title: "Casamento", theme: "Clássico" };

describe("resumo do evento do contratante", () => {
  const invoke = vi.fn();
  const client = { functions: { invoke } } as unknown as SupabaseClient;
  const onSignOut = vi.fn();

  beforeEach(() => {
    vi.clearAllMocks();
    invoke.mockResolvedValue({ data: { events: [eventOne] }, error: null });
  });

  it("exibe somente os campos permitidos e o resumo de RSVP", async () => {
    render(<ClientEventHome client={client} onSignOut={onSignOut} />);
    expect(await screen.findByRole("heading", { name: "Aniversário do João" })).toBeInTheDocument();
    expect(screen.getByText("Minecraft")).toBeInTheDocument();
    expect(screen.getByText("Rua Exemplo, 100")).toBeInTheDocument();
    expect(screen.getByText("12")).toBeInTheDocument();
    expect(screen.getByText("5")).toBeInTheDocument();
    expect(invoke).toHaveBeenCalledWith("client-portal-event", { body: {} });
  });

  it("permite selecionar apenas eventos retornados pela função segura", async () => {
    invoke.mockResolvedValue({ data: { events: [eventOne, eventTwo] }, error: null });
    render(<ClientEventHome client={client} onSignOut={onSignOut} />);
    expect(await screen.findByRole("heading", { name: "Aniversário do João" })).toBeInTheDocument();
    fireEvent.click(screen.getByRole("button", { name: "Casamento" }));
    expect(screen.getByRole("heading", { name: "Casamento" })).toBeInTheDocument();
  });

  it("não exibe dados se a função de autorização falhar", async () => {
    invoke.mockResolvedValue({ data: null, error: new Error("forbidden") });
    render(<ClientEventHome client={client} onSignOut={onSignOut} />);
    expect(await screen.findByRole("alert")).toHaveTextContent(/não foi possível carregar seus eventos/i);
    expect(screen.queryByRole("heading", { name: "Aniversário do João" })).not.toBeInTheDocument();
  });

  it("permite encerrar a sessão", async () => {
    render(<ClientEventHome client={client} onSignOut={onSignOut} />);
    await waitFor(() => expect(screen.getByRole("button", { name: "Sair" })).toBeInTheDocument());
    fireEvent.click(screen.getByRole("button", { name: "Sair" }));
    expect(onSignOut).toHaveBeenCalled();
  });
});
