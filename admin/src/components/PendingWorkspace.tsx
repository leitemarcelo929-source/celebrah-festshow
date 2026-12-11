import { useCallback, useEffect, useState } from "react";
import type { SupabaseClient } from "@supabase/supabase-js";
import type { Session } from "@supabase/supabase-js";

type AddonRequest = {
  addon_id: string;
  tenant_id: string;
  event_id: string;
  client_name: string;
  event_title: string;
  block_size: 20 | 50 | 100;
  discount_percent: number;
  calculated_price_cents: number;
  requested_at: string;
  requested_by_email: string | null;
};

function money(cents: number) {
  return (cents / 100).toLocaleString("pt-BR", { style: "currency", currency: "BRL" });
}

export default function PendingWorkspace({ client, session }: { client: SupabaseClient; session: Session }) {
  const [authorized, setAuthorized] = useState(false);
  const [requests, setRequests] = useState<AddonRequest[]>([]);
  const [loading, setLoading] = useState(true);
  const [busyId, setBusyId] = useState("");
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");

  const loadRequests = useCallback(async () => {
    setLoading(true);
    setError("");
    const { data, error: invokeError } = await client.functions.invoke("manage-client-guest-addons", {
      body: { action: "list" },
    });
    if (invokeError || data?.authorized !== true || !Array.isArray(data?.requests)) {
      setAuthorized(false);
      setLoading(false);
      return;
    }
    setAuthorized(true);
    setRequests(data.requests as AddonRequest[]);
    setLoading(false);
  }, [client]);

  useEffect(() => { void loadRequests(); }, [loadRequests]);

  async function activate(item: AddonRequest) {
    setBusyId(item.addon_id);
    setError("");
    setMessage("");
    const { data, error: invokeError } = await client.functions.invoke("manage-client-guest-addons", {
      body: {
        action: "activate",
        tenantId: item.tenant_id,
        eventId: item.event_id,
        addonId: item.addon_id,
      },
    });
    if (invokeError || data?.activated !== true) {
      setError("Não foi possível confirmar este adicional. Atualize a lista e tente novamente.");
      setBusyId("");
      return;
    }
    setMessage(`Bloco de ${item.block_size} convidados ativado para ${item.event_title}.`);
    setBusyId("");
    await loadRequests();
  }

  async function signOut() { await client.auth.signOut(); }

  return <main className="auth-screen"><section className={authorized ? "auth-card pending-card addon-admin-card" : "auth-card pending-card"}>
    <div className="auth-brand"><span className="brand-mark">C</span><span><strong>CELEBRAH</strong><small>FESTSHOW</small></span></div>
    {authorized ? <>
      <div className="auth-eyebrow">PAINEL INTERNO · COMERCIAL</div>
      <h1>Adicionais de convidados</h1>
      <p className="auth-intro">Solicitações aguardando confirmação da equipe. Ao ativar, as novas vagas ficam disponíveis imediatamente no portal do contratante.</p>
      {error && <div className="auth-error" role="alert">{error}</div>}
      {message && <div className="auth-success" role="status">{message}</div>}
      {loading ? <p className="auth-intro">Carregando solicitações…</p> : requests.length === 0 ? <div className="auth-warning"><strong>Nenhuma solicitação pendente</strong><p>Quando um contratante solicitar mais convidados, o pedido aparecerá aqui.</p></div> :
        <div className="addon-request-list">{requests.map((item) => <article className="addon-request" key={item.addon_id}>
          <div className="addon-request-top"><strong>{item.event_title}</strong><span>{item.block_size} convidados</span></div>
          <p>{item.client_name}</p>
          <div className="addon-request-meta"><span>{item.discount_percent}% de desconto</span><strong>{money(item.calculated_price_cents)}</strong></div>
          <small>Solicitado em {new Date(item.requested_at).toLocaleString("pt-BR")}{item.requested_by_email ? ` · ${item.requested_by_email}` : ""}</small>
          <button className="auth-submit" disabled={busyId !== ""} onClick={() => void activate(item)}>
            {busyId === item.addon_id ? "Confirmando…" : "Confirmar contratação e liberar vagas"}
          </button>
        </article>)}</div>}
      <button className="auth-secondary" onClick={() => void loadRequests()} disabled={loading || busyId !== ""}>Atualizar solicitações</button>
    </> : <>
      <div className="auth-eyebrow">CONTA AUTENTICADA</div>
      <h1>Estamos validando seu acesso</h1>
      <p className="auth-intro">A conta <strong>{session.user.email}</strong> foi autenticada. O painel só será aberto depois de confirmar a associação desta conta ao espaço de trabalho correto.</p>
      <div className="auth-warning"><strong>Etapa de autorização ainda em construção</strong><p>Esta proteção impede que uma conta recém-criada ou sem vínculo acesse dados de outros clientes. Nenhum dado do painel será exibido antes dessa validação.</p></div>
    </>}
    <button className="auth-submit" onClick={signOut}>Sair da conta</button>
    <div className="auth-footer">CELEBRAH FESTSHOW · ACESSO PROTEGIDO</div>
  </section></main>;
}
