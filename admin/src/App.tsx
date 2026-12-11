import { useEffect, useState } from "react";
import type { Session } from "@supabase/supabase-js";
import AuthPage from "./components/AuthPage";
import PendingWorkspace from "./components/PendingWorkspace";
import PasswordUpdatePage from "./components/PasswordUpdatePage";
import DashboardPreview from "./DashboardPreview";
import ClientPortalGate from "./components/ClientPortalGate";
import { isSupabaseConfigured, supabase } from "./lib/supabase";

export default function App() {
  const previewMode = new URLSearchParams(window.location.search).get("preview") === "1";
  const client = supabase;
  const [session, setSession] = useState<Session | null>(null);
  const [passwordRecovery, setPasswordRecovery] = useState(() => {
    const hashType = new URLSearchParams(window.location.hash.replace(/^#/, "")).get("type");
    const queryType = new URLSearchParams(window.location.search).get("type");
    return hashType === "recovery" || queryType === "recovery";
  });
  const [loading, setLoading] = useState(Boolean(client));

  useEffect(() => {
    if (!client) return;
    let active = true;
    const { data: listener } = client.auth.onAuthStateChange((event, nextSession) => {
      if (active) {
        if (event === "PASSWORD_RECOVERY") setPasswordRecovery(true);
        if (event === "SIGNED_OUT") setPasswordRecovery(false);
        setSession(nextSession);
        setLoading(false);
      }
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

  if (window.location.pathname.startsWith("/client")) return <ClientPortalGate client={client} configured={isSupabaseConfigured} />;
  if (previewMode) return <DashboardPreview />;
  if (!client || !isSupabaseConfigured) return <AuthPage client={null} configured={false} />;
  if (loading) return <main className="auth-screen"><section className="auth-card"><div className="auth-brand"><span className="brand-mark">C</span><span><strong>CELEBRAH</strong><small>FESTSHOW</small></span></div><p className="auth-intro">Verificando sua sessão segura…</p></section></main>;
  if (!session) return <AuthPage client={client} configured={true} />;
  if (passwordRecovery) return <PasswordUpdatePage client={client} />;
  return <PendingWorkspace client={client} session={session} />;
}
