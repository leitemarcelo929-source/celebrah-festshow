import { useEffect, useMemo, useState } from "react";
import type { SupabaseClient } from "@supabase/supabase-js";
import ClientGuestManager from "./ClientGuestManager";

type PortalEvent = {
  event_id: string;
  title: string;
  event_type: string | null;
  theme: string | null;
  starts_at: string | null;
  ends_at: string | null;
  venue_name: string | null;
  venue_address: string | null;
  venue_maps_url: string | null;
  status: string;
  client_name: string;
  total_guests: number;
  confirmed_guests: number;
  declined_guests: number;
  maybe_guests: number;
  pending_guests: number;
};

function formatDate(value: string | null) {
  if (!value) return "Data ainda não definida";
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return "Data a confirmar";
  return new Intl.DateTimeFormat("pt-BR", {
    dateStyle: "full", timeStyle: "short",
  }).format(date);
}

export default function ClientEventHome({ client, onSignOut, notice = "" }: {
  client: SupabaseClient; onSignOut: () => void; notice?: string;
}) {
  const [events, setEvents] = useState<PortalEvent[]>([]);
  const [selectedId, setSelectedId] = useState("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [refreshKey, setRefreshKey] = useState(0);

  useEffect(() => {
    let active = true;
    setError("");
    client.functions.invoke("client-portal-event", { body: {} })
      .then(({ data, error: invokeError }) => {
        if (!active) return;
        if (invokeError || !Array.isArray(data?.events)) {
          setError("Não foi possível carregar seus eventos agora. Tente novamente.");
          return;
        }
        setEvents(data.events as PortalEvent[]);
        setSelectedId(current => data.events.some((event: PortalEvent) => event.event_id === current)
          ? current : (data.events[0] as PortalEvent | undefined)?.event_id ?? "");
      })
      .catch(() => {
        if (active) setError("Não foi possível carregar seus eventos agora. Tente novamente.");
      })
      .finally(() => { if (active) setLoading(false); });
    return () => { active = false; };
  }, [client, refreshKey]);

  const selected = useMemo(
    () => events.find(event => event.event_id === selectedId) ?? events[0] ?? null,
    [events, selectedId],
  );

  if (loading) return <main className="auth-screen"><section className="auth-card"><div className="auth-brand"><span className="brand-mark">C</span><span><strong>CELEBRAH</strong><small>FESTSHOW</small></span></div><p className="auth-intro">Carregando somente os eventos autorizados para sua conta…</p></section></main>;

  return (
    <main className="client-portal-screen">
      <header className="client-portal-header">
        <div className="auth-brand"><span className="brand-mark">C</span><span><strong>CELEBRAH</strong><small>FESTSHOW</small></span></div>
        <div className="client-portal-header-right"><span>PORTAL DO CONTRATANTE</span><button type="button" onClick={onSignOut}>Sair</button></div>
      </header>
      <section className="client-portal-content">
        <div className="client-portal-welcome"><div className="auth-eyebrow">ÁREA DO SEU EVENTO</div><h1>Seu evento, em um só lugar.</h1><p>As informações abaixo pertencem somente aos eventos vinculados à sua conta.</p></div>
        {notice && <div className="auth-warning" role="alert">{notice}</div>}
        {error && <div className="auth-error" role="alert">{error}</div>}
        {!error && events.length === 0 && <div className="client-portal-empty"><strong>Nenhum evento autorizado nesta conta</strong><p>Entre usando o e-mail cadastrado na contratação e abra o convite individual enviado pela equipe CELEBRAH.</p></div>}
        {events.length > 1 && <div className="client-event-picker" aria-label="Seus eventos">
          {events.map(event => <button key={event.event_id} type="button" className={selected?.event_id === event.event_id ? "selected" : ""}
            onClick={() => setSelectedId(event.event_id)}>{event.title}</button>)}
        </div>}
        {selected && <article className="client-event-card">
          <div className="client-event-top"><div><div className="auth-eyebrow">EVENTO CONTRATADO</div><h2>{selected.title}</h2><p>{selected.client_name}</p></div><span className="client-event-status">{selected.status.replaceAll("_", " ")}</span></div>
          <div className="client-event-details">
            <div><span>DATA E HORÁRIO</span><strong>{formatDate(selected.starts_at)}</strong></div>
            {selected.theme && <div><span>TEMA</span><strong>{selected.theme}</strong></div>}
            {selected.event_type && <div><span>TIPO</span><strong>{selected.event_type}</strong></div>}
            {selected.venue_name && <div><span>LOCAL</span><strong>{selected.venue_name}</strong></div>}
            {selected.venue_address && <div><span>ENDEREÇO</span><strong>{selected.venue_address}</strong></div>}
            {selected.venue_maps_url && <a href={selected.venue_maps_url} target="_blank" rel="noreferrer">Abrir rota do evento</a>}
          </div>
          <div className="client-rsvp-summary">
            <div><span>CONVIDADOS</span><strong>{selected.total_guests}</strong></div>
            <div><span>CONFIRMADOS</span><strong>{selected.confirmed_guests}</strong></div>
            <div><span>PENDENTES</span><strong>{selected.pending_guests}</strong></div>
            <div><span>NÃO VÃO</span><strong>{selected.declined_guests}</strong></div>
            <div><span>TALVEZ</span><strong>{selected.maybe_guests}</strong></div>
          </div>
          <div className="client-event-next"><strong>Lista e confirmações</strong><p>Gerencie seus contatos abaixo. O status de presença é atualizado pelo próprio convidado e fica disponível para consulta nesta área.</p></div>
        </article>}
        {selected && <ClientGuestManager client={client} eventId={selected.event_id} eventTitle={selected.title} eventStartsAt={selected.starts_at} onChanged={() => setRefreshKey(value => value + 1)} /> }
      </section>
      <footer className="client-portal-footer">CELEBRAH FESTSHOW · ACESSO INDIVIDUAL E PROTEGIDO</footer>
    </main>
  );
}
