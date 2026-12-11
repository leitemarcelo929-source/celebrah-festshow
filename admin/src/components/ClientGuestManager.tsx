import { useCallback, useEffect, useState, type FormEvent } from "react";
import type { SupabaseClient } from "@supabase/supabase-js";

type Guest = {
  guest_id: string;
  full_name: string;
  phone: string | null;
  email: string | null;
  rsvp: "pending" | "confirmed" | "declined" | "maybe";
  responded_at: string | null;
};

function rsvpLabel(status: Guest["rsvp"]) {
  if (status === "confirmed") return "Confirmado";
  if (status === "declined") return "Não vai";
  if (status === "maybe") return "Talvez";
  return "Pendente";
}

export default function ClientGuestManager({ client, eventId, onChanged }: {
  client: SupabaseClient; eventId: string; onChanged: () => void;
}) {
  const [guests, setGuests] = useState<Guest[]>([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [fullName, setFullName] = useState("");
  const [phone, setPhone] = useState("");
  const [email, setEmail] = useState("");
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");

  const loadGuests = useCallback(async () => {
    setLoading(true);
    try {
      const { data, error: invokeError } = await client.functions.invoke("client-portal-guests", {
        body: { action: "list", eventId },
      });
      if (invokeError || !Array.isArray(data?.guests)) {
        setError("Não foi possível carregar a lista de convidados.");
      } else {
        setGuests(data.guests as Guest[]);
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
      <div className="client-guests-heading"><div><div className="auth-eyebrow">ORGANIZAÇÃO DA FESTA</div><h2>Lista de convidados</h2><p>Cadastre e atualize os contatos. A confirmação de presença é registrada pelo próprio convidado.</p></div><span>{guests.length} {guests.length === 1 ? "convidado" : "convidados"}</span></div>
      {error && <div className="auth-error" role="alert">{error}</div>}
      {message && <div className="auth-success" role="status">{message}</div>}
      <form className="client-guest-form" onSubmit={submit} aria-label="Cadastro de convidado">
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
      </form>
      <div className="client-guest-list">
        {loading ? <p className="client-guest-empty">Carregando convidados…</p> :
          guests.length === 0 ? <p className="client-guest-empty">Ainda não há convidados cadastrados. Use o formulário acima para começar.</p> :
          guests.map(guest => <article className="client-guest-row" key={guest.guest_id}>
            <div className="client-guest-main"><strong>{guest.full_name}</strong><span>{guest.phone || "Telefone não informado"}{guest.email ? ` · ${guest.email}` : ""}</span></div>
            <span className={`client-guest-rsvp rsvp-${guest.rsvp}`}>{rsvpLabel(guest.rsvp)}</span>
            <div className="client-guest-actions"><button type="button" onClick={() => editGuest(guest)}>Editar</button><button type="button" onClick={() => void deleteGuest(guest)}>Excluir</button></div>
          </article>)}
      </div>
    </section>
  );
}
