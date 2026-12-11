import { useEffect, useRef, useState } from "react";
import type { Session, SupabaseClient } from "@supabase/supabase-js";
import ClientAuthPage from "./ClientAuthPage";
import PasswordUpdatePage from "./PasswordUpdatePage";

export default function ClientPortalGate({ client, configured }: { client: SupabaseClient | null; configured: boolean }) {
  const token = new URLSearchParams(window.location.search).get("token") ?? "";
  const [session, setSession] = useState<Session | null>(null);
  const [loading, setLoading] = useState(Boolean(client));
  const [busy, setBusy] = useState(false);
  const [accepted, setAccepted] = useState(false);
  const [error, setError] = useState("");
  const [passwordRecovery, setPasswordRecovery] = useState(() => {
    const hashType = new URLSearchParams(window.location.hash.replace(/^#/, "")).get("type");
    const queryType = new URLSearchParams(window.location.search).get("type");
    return hashType === "recovery" || queryType === "recovery";
  });
  const attempted = useRef("");

  useEffect(() => {
    if (!client) return;
    let active = true;
    const { data: listener } = client.auth.onAuthStateChange((event, nextSession) => {
      if (!active) return;
      if (event === "PASSWORD_RECOVERY") setPasswordRecovery(true);
      if (event === "SIGNED_OUT") {
        setPasswordRecovery(false);
        setAccepted(false);
        setError("");
        attempted.current = "";
      }
      setSession(nextSession);
      setLoading(false);
    });
    client.auth.getSession().then(({ data }) => {
      if (active) {
        setSession(data.session);
        setLoading(false);
      }
    });
    return () => {
      active = false;
      listener.subscription.unsubscribe();
    };
  }, [client]);

  useEffect(() => {
    if (!client || !session || !token || accepted || busy) return;
    const attemptKey = `${session.user.id}:${token}`;
    if (attempted.current === attemptKey) return;
    attempted.current = attemptKey;
    setBusy(true);
    setError("");
    client.functions.invoke("accept-client-portal-invite", { body: { token } })
      .then(({ data, error: invokeError }) => {
        if (invokeError || !data?.accepted) {
          setError("Não foi possível confirmar este convite. Verifique se entrou com o e-mail informado na contratação e se o link ainda está válido.");
          return;
        }
        setAccepted(true);
        window.history.replaceState({}, "", "/client");
      })
      .catch(() => setError("Não foi possível confirmar o convite neste momento. Tente novamente."))
      .finally(() => setBusy(false));
  }, [client, session, token, accepted, busy]);

  async function signOut() {
    if (client) await client.auth.signOut();
  }

  if (!configured || !client) return <ClientAuthPage client={null} configured={false} tokenPresent={Boolean(token)} />;
  if (loading) return <main className="auth-screen"><section className="auth-card"><div className="auth-brand"><span className="brand-mark">C</span><span><strong>CELEBRAH</strong><small>FESTSHOW</small></span></div><p className="auth-intro">Verificando sua sessão segura…</p></section></main>;
  if (passwordRecovery && session) return <PasswordUpdatePage client={client} />;
  if (!session) return <ClientAuthPage client={client} configured={true} tokenPresent={Boolean(token)} />;
  if (busy) return <main className="auth-screen"><section className="auth-card"><div className="auth-brand"><span className="brand-mark">C</span><span><strong>CELEBRAH</strong><small>FESTSHOW</small></span></div><p className="auth-intro">Confirmando seu acesso individual…</p></section></main>;

  return (
    <main className="auth-screen">
      <section className="auth-card">
        <div className="auth-brand"><span className="brand-mark">C</span><span><strong>CELEBRAH</strong><small>FESTSHOW</small></span></div>
        <div className="auth-eyebrow">PORTAL DO CONTRATANTE</div>
        <h1>{accepted ? "Acesso confirmado" : "Conta autenticada"}</h1>
        <p className="auth-intro">Você entrou como <strong>{session.user.email}</strong>.</p>
        {error && <div className="auth-error" role="alert">{error}</div>}
        {accepted
          ? <div className="auth-success" role="status">Seu acesso individual foi confirmado. A área de organização do evento está sendo finalizada e será liberada após os testes de segurança.</div>
          : <div className="auth-warning" role="status"><strong>Convite de acesso necessário</strong><p>Para abrir sua festa, utilize o link individual enviado pela equipe CELEBRAH. Esta conta ainda não tem um evento autorizado nesta sessão.</p></div>}
        <button className="auth-submit" onClick={signOut}>Sair da conta</button>
        <div className="auth-footer">CELEBRAH FESTSHOW · ACESSO INDIVIDUAL</div>
      </section>
    </main>
  );
}
