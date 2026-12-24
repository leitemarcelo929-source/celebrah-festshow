import { useCallback, useEffect, useMemo, useState, type FormEvent } from "react";
import type { SupabaseClient } from "@supabase/supabase-js";

type Entitlement = {
  base_limit: number;
  bonus_limit: number;
  additional_limit: number;
  total_limit: number;
  registered_guests: number;
  remaining_guests: number;
  base_price_cents: number;
  price_30_cents: number | null;
  price_50_cents: number | null;
  price_100_cents: number | null;
  pending_addons: number;
};

type Guest = {
  guest_id: string;
  full_name: string;
  phone: string | null;
  email: string | null;
  rsvp: "pending" | "confirmed" | "declined" | "maybe";
  responded_at: string | null;
  invitation_sent_at?: string | null;
};

function rsvpLabel(status: Guest["rsvp"]) {
  if (status === "confirmed") return "Confirmado";
  if (status === "declined") return "Não vai";
  if (status === "maybe") return "Talvez";
  return "Pendente";
}

export default function ClientGuestManager({ client, eventId, onChanged, eventTitle = "seu evento", eventStartsAt = null }: {
  client: SupabaseClient; eventId: string; onChanged: () => void; eventTitle?: string; eventStartsAt?: string | null;
}) {
  const [guests, setGuests] = useState<Guest[]>([]);
  const [entitlement, setEntitlement] = useState<Entitlement | null>(null);
  const [requestingAddon, setRequestingAddon] = useState<number | null>(null);
  const [sendingGuestId, setSendingGuestId] = useState<string | null>(null);
  const [customAddonSize, setCustomAddonSize] = useState("");
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [fullName, setFullName] = useState("");
  const [phone, setPhone] = useState("");
  const [email, setEmail] = useState("");
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [searchTerm, setSearchTerm] = useState("");
  const [rsvpFilter, setRsvpFilter] = useState<"all" | Guest["rsvp"]>("all");
  const [sendFilter, setSendFilter] = useState<"all" | "sent" | "not_sent">("all");

  const visibleGuests = useMemo(() => guests
    .filter(guest => guest.full_name.toLocaleLowerCase("pt-BR").includes(searchTerm.trim().toLocaleLowerCase("pt-BR")))
    .filter(guest => rsvpFilter === "all" || guest.rsvp === rsvpFilter)
    .filter(guest => sendFilter === "all" || (sendFilter === "sent" ? Boolean(guest.invitation_sent_at) : !guest.invitation_sent_at))
    .sort((a, b) => a.full_name.localeCompare(b.full_name, "pt-BR", { sensitivity: "base" })),
  [guests, searchTerm, rsvpFilter, sendFilter]);

  function exportGuestsCsv() {
    const headers = ["Nome", "Telefone", "E-mail", "RSVP", "Envio do convite", "Enviado em"];
    const rows = visibleGuests.map(guest => [guest.full_name, guest.phone ?? "", guest.email ?? "", rsvpLabel(guest.rsvp), guest.invitation_sent_at ? "Enviado (registro manual)" : "Não registrado", guest.invitation_sent_at ? new Intl.DateTimeFormat("pt-BR", { dateStyle: "short", timeStyle: "short" }).format(new Date(guest.invitation_sent_at)) : ""]);
    const csv = [headers, ...rows].map(row => row.map(value => '"' + String(value).replaceAll('"', '""') + '"').join(";")).join("\r\n");
    const blob = new Blob(["\uFEFF", csv], { type: "text/csv;charset=utf-8;" });
    const url = URL.createObjectURL(blob);
    const link = document.createElement("a");
    link.href = url;
    link.download = "celebrah-lista-de-convidados.csv";
    document.body.appendChild(link);
    link.click();
    link.remove();
    URL.revokeObjectURL(url);
  }

  const loadGuests = useCallback(async () => {
    setLoading(true);
    try {
      const { data, error: invokeError } = await client.functions.invoke("client-portal-guests", {
        body: { action: "list", eventId },
      });
      if (invokeError || !Array.isArray(data?.guests) || !data?.entitlement) {
        setError("Não foi possível carregar a lista de convidados e o limite contratado.");
      } else {
        setGuests(data.guests as Guest[]);
        setEntitlement(data.entitlement as Entitlement);
        setError("");
      }
    } catch {
      setError("Não foi possível carregar a lista de convidados.");
    } finally {
      setLoading(false);
    }
  }, [client, eventId]);

  useEffect(() => { void loadGuests(); }, [loadGuests]);

  function resetForm() {
    setEditingId(null); setFullName(""); setPhone(""); setEmail("");
  }

  function editGuest(guest: Guest) {
    setEditingId(guest.guest_id); setFullName(guest.full_name);
    setPhone(guest.phone ?? ""); setEmail(guest.email ?? "");
    setMessage(""); setError("");
  }

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setError(""); setMessage("");
    if (!fullName.trim()) { setError("Informe o nome do convidado."); return; }
    setSaving(true);
    const action = editingId ? "update" : "create";
    try {
      const { data, error: invokeError } = await client.functions.invoke("client-portal-guests", {
        body: { action, eventId, ...(editingId ? { guestId: editingId } : {}),
          fullName: fullName.trim(), phone: phone.trim(), email: email.trim() },
      });
      if (invokeError || !data?.guest) {
        setError("Não foi possível salvar este convidado. Verifique os dados e tente novamente.");
      } else {
        setMessage(editingId ? "Convidado atualizado." : "Convidado adicionado.");
        resetForm();
        await loadGuests();
        onChanged();
      }
    } catch {
      setError("Não foi possível salvar este convidado. Tente novamente.");
    } finally {
      setSaving(false);
    }
  }

  async function requestAddon(blockSize: number) {
    setRequestingAddon(blockSize);
    setError(""); setMessage("");
    try {
      const { data, error: invokeError } = await client.functions.invoke("client-portal-guests", {
        body: { action: "request_addon", eventId, blockSize },
      });
      if (invokeError || !data?.addon) {
        const reason = data?.error;
        setError(reason === "guest_addon_price_not_configured"
          ? "O preço-base deste pacote ainda não está configurado. Entre em contato com a CELEBRAH."
          : "Não foi possível registrar a solicitação do adicional.");
        return;
      }
      setMessage("Solicitação registrada. A equipe CELEBRAH confirmará a contratação antes de liberar os novos cadastros.");
      await loadGuests();
    } catch {
      setError("Não foi possível registrar a solicitação do adicional.");
    } finally {
      setRequestingAddon(null);
    }
  }

  function sendWhatsAppReminder(guest: Guest) {
    const digits = (guest.phone ?? "").replace(/\D/g, "");
    const international = digits.startsWith("55") ? digits : `55${digits}`;
    if (international.length < 12 || international.length > 13) {
      setError("Este contato precisa de um telefone válido com DDD para abrir o WhatsApp.");
      return;
    }
    const dateText = eventStartsAt
      ? new Intl.DateTimeFormat("pt-BR", { dateStyle: "full", timeStyle: "short" }).format(new Date(eventStartsAt))
      : "data a confirmar";
    const firstName = guest.full_name.trim().split(/\s+/)[0] || guest.full_name;
    const reminder = `Olá, ${firstName}! Tudo bem? Estamos passando para lembrar do convite para ${eventTitle}, marcado para ${dateText}. Quando puder, confirme sua presença pelo convite que recebeu. Será um prazer contar com você!`;
    window.open(`https://wa.me/${international}?text=${encodeURIComponent(reminder)}`, "_blank", "noopener,noreferrer");
  }

  async function markInvitationSent(guest: Guest) {
    setSendingGuestId(guest.guest_id);
    setError(""); setMessage("");
    try {
      const { data, error: invokeError } = await client.functions.invoke("client-portal-guests", {
        body: { action: "mark_invitation_sent", eventId, guestId: guest.guest_id },
      });
      if (invokeError || typeof data?.invitation_sent_at !== "string") {
        setError("Não foi possível registrar o envio deste convite.");
        return;
      }
      setMessage("Envio registrado. Esta marcação confirma o registro manual, não a entrega pelo WhatsApp.");
      await loadGuests();
    } catch {
      setError("Não foi possível registrar o envio deste convite.");
    } finally {
      setSendingGuestId(null);
    }
  }

  async function deleteGuest(guest: Guest) {
    if (!window.confirm(`Deseja excluir ${guest.full_name} da lista?`)) return;
    setError(""); setMessage("");
    try {
      const { data, error: invokeError } = await client.functions.invoke("client-portal-guests", {
        body: { action: "delete", eventId, guestId: guest.guest_id },
      });
      if (invokeError || data?.deleted !== true) {
        setError("Não foi possível excluir este convidado.");
        return;
      }
      setMessage("Convidado excluído.");
      await loadGuests();
      onChanged();
    } catch {
      setError("Não foi possível excluir este convidado.");
    }
  }

  return (
    <section className="client-guests-section">
      <div className="client-guests-heading"><div><div className="auth-eyebrow">ORGANIZAÇÃO DA FESTA</div><h2>Lista de convidados</h2><p>Cadastre e atualize os contatos. A confirmação de presença é registrada pelo próprio convidado. Para quem ainda não respondeu, prepare um lembrete individual pelo WhatsApp.</p></div><span>{guests.length} {guests.length === 1 ? "convidado" : "convidados"}</span></div>
      {entitlement && <div className="client-guest-entitlement" aria-live="polite">
        <strong>{entitlement.base_limit} convidados contratados + {entitlement.bonus_limit} bônus CELEBRAH</strong><span>Capacidade atual: {entitlement.total_limit} convidados</span>
        <span>{entitlement.registered_guests} cadastrados · {entitlement.remaining_guests} vagas disponíveis</span>
        {entitlement.pending_addons > 0 && <span>{entitlement.pending_addons} solicitação(ões) de adicional aguardando confirmação.</span>}
      </div>}
      {error && <div className="auth-error" role="alert">{error}</div>}
      {message && <div className="auth-success" role="status">{message}</div>}
      {entitlement && entitlement.remaining_guests <= 0 && <div className="client-guest-form" role="status">
        <div className="client-guest-form-title">Limite de convidados atingido</div>
        <p>Para cadastrar mais pessoas, solicite um bloco adicional. Os novos lugares serão liberados após a confirmação da contratação pela CELEBRAH.</p>
        <div className="client-guest-form-actions">
          <button type="button" className="client-guest-save" disabled={requestingAddon !== null || entitlement.price_30_cents === null} onClick={() => void requestAddon(30)}>
            {requestingAddon === 30 ? "Enviando…" : `Solicitar +30 · ${entitlement.price_30_cents === null ? "Preço indisponível" : (entitlement.price_30_cents / 100).toLocaleString("pt-BR", { style: "currency", currency: "BRL" })}`}
          </button>
          <button type="button" className="client-guest-save" disabled={requestingAddon !== null || entitlement.price_50_cents === null} onClick={() => void requestAddon(50)}>
            {requestingAddon === 50 ? "Enviando…" : `Solicitar +50 · ${entitlement.price_50_cents === null ? "Preço indisponível" : (entitlement.price_50_cents / 100).toLocaleString("pt-BR", { style: "currency", currency: "BRL" })}`}
          </button>
          <button type="button" className="client-guest-save" disabled={requestingAddon !== null || entitlement.price_100_cents === null} onClick={() => void requestAddon(100)}>
            {requestingAddon === 100 ? "Enviando…" : `Solicitar +100 · ${entitlement.price_100_cents === null ? "Preço indisponível" : (entitlement.price_100_cents / 100).toLocaleString("pt-BR", { style: "currency", currency: "BRL" })}`}
          </button>
          <label className="client-guest-addon-custom">Outra quantidade (acima de 100)
            <input type="number" min="101" step="1" value={customAddonSize} onChange={event => setCustomAddonSize(event.target.value)} />
          </label>
          <button type="button" className="client-guest-save"
            disabled={requestingAddon !== null || entitlement.base_price_cents <= 0 || !Number.isInteger(Number(customAddonSize)) || Number(customAddonSize) <= 100}
            onClick={() => void requestAddon(Number(customAddonSize))}>
            {requestingAddon === Number(customAddonSize) ? "Enviando…" : `Solicitar +${customAddonSize || "…"} · ${entitlement.base_price_cents > 0 && Number(customAddonSize) > 100 ? (entitlement.base_price_cents * Number(customAddonSize) * 0.7 / 10000).toLocaleString("pt-BR", { style: "currency", currency: "BRL" }) : "Informe uma quantidade válida"}`}
          </button>
        </div>
      </div>}
      {(entitlement === null || entitlement.remaining_guests > 0 || editingId !== null) && <form className="client-guest-form" onSubmit={submit} aria-label="Cadastro de convidado">
        <div className="client-guest-form-title">{editingId ? "Editar convidado" : "Adicionar convidado"}</div>
        <div className="client-guest-fields">
          <label>Nome completo<input required maxLength={160} value={fullName} onChange={e => setFullName(e.target.value)} placeholder="Nome do convidado" /></label>
          <label>Telefone<input maxLength={40} value={phone} onChange={e => setPhone(e.target.value)} placeholder="(21) 99999-9999" /></label>
          <label>E-mail (opcional)<input type="email" maxLength={254} value={email} onChange={e => setEmail(e.target.value)} placeholder="convidado@email.com" /></label>
        </div>
        <div className="client-guest-form-actions">
          {editingId && <button type="button" className="client-guest-cancel" onClick={resetForm}>Cancelar</button>}
          <button type="submit" className="client-guest-save" disabled={saving}>{saving ? "Salvando…" : editingId ? "Salvar alterações" : "Adicionar à lista"}</button>
        </div>
      </form>}
      <div className="client-guest-tools" aria-label="Buscar, filtrar e exportar convidados">
        <label>Buscar por nome<input type="search" value={searchTerm} onChange={event => setSearchTerm(event.target.value)} placeholder="Digite o nome do convidado" /></label>
        <label>Filtrar por confirmação<select value={rsvpFilter} onChange={event => setRsvpFilter(event.target.value as "all" | Guest["rsvp"])}>
          <option value="all">Todas as situações</option><option value="confirmed">Confirmados</option>
          <option value="pending">Pendentes</option><option value="declined">Não vão</option><option value="maybe">Talvez</option>
        </select></label>
        <label>Filtrar por envio<select value={sendFilter} onChange={event => setSendFilter(event.target.value as "all" | "sent" | "not_sent")}>
          <option value="all">Todos os convites</option><option value="sent">Envio registrado</option><option value="not_sent">Sem registro de envio</option>
        </select></label>
        <button type="button" onClick={exportGuestsCsv} disabled={loading || visibleGuests.length === 0}>Exportar lista CSV ({visibleGuests.length})</button>
      </div>
      <div className="client-guest-list" aria-live="polite">
        {loading ? <p className="client-guest-empty">Carregando convidados…</p> :
          guests.length === 0 ? <p className="client-guest-empty">Ainda não há convidados cadastrados. Use o formulário acima para começar.</p> :
          visibleGuests.length === 0 ? <p className="client-guest-empty">Nenhum convidado corresponde à busca e ao filtro selecionados.</p> :
          visibleGuests.map(guest => <article className="client-guest-row" key={guest.guest_id}>
            <div className="client-guest-main"><strong>{guest.full_name}</strong><span>{guest.phone || "Telefone não informado"}{guest.email ? ` · ${guest.email}` : ""}</span></div>
            <span className={`client-guest-rsvp rsvp-${guest.rsvp}`}>{rsvpLabel(guest.rsvp)}</span>
            {guest.rsvp === "pending" && <div className="client-guest-reminder">
              <span>Lembrete de confirmação</span>
              <button type="button" disabled={!guest.phone?.trim()} onClick={() => sendWhatsAppReminder(guest)}>Preparar lembrete no WhatsApp</button>
            </div>}
            <div className="client-guest-send-status">
              {guest.invitation_sent_at
                ? <span>Envio registrado: {new Intl.DateTimeFormat("pt-BR", { dateStyle: "short", timeStyle: "short" }).format(new Date(guest.invitation_sent_at))}</span>
                : <span>Convite ainda não marcado como enviado</span>}
              <button type="button" disabled={sendingGuestId !== null} onClick={() => void markInvitationSent(guest)}>
                {sendingGuestId === guest.guest_id ? "Registrando…" : guest.invitation_sent_at ? "Registrar reenvio" : "Registrar envio"}
              </button>
            </div>
            <div className="client-guest-actions"><button type="button" onClick={() => editGuest(guest)}>Editar</button><button type="button" onClick={() => void deleteGuest(guest)}>Excluir</button></div>
          </article>)}
      </div>
    </section>
  );
}
