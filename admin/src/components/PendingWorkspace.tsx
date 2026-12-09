import type { SupabaseClient } from "@supabase/supabase-js";
import type { Session } from "@supabase/supabase-js";

export default function PendingWorkspace({ client, session }: { client: SupabaseClient; session: Session }) {
  async function signOut() { await client.auth.signOut(); }
  return <main className="auth-screen"><section className="auth-card pending-card"><div className="auth-brand"><span className="brand-mark">C</span><span><strong>CELEBRAH</strong><small>FESTSHOW</small></span></div><div className="auth-eyebrow">CONTA AUTENTICADA</div><h1>Estamos validando seu acesso</h1><p className="auth-intro">A conta <strong>{session.user.email}</strong> foi autenticada. O painel só será aberto depois de confirmar a associação desta conta ao espaço de trabalho correto.</p><div className="auth-warning"><strong>Etapa de autorização ainda em construção</strong><p>Esta proteção impede que uma conta recém-criada ou sem vínculo acesse dados de outros clientes. Nenhum dado do painel será exibido antes dessa validação.</p></div><button className="auth-submit" onClick={signOut}>Sair da conta</button><div className="auth-footer">CELEBRAH FESTSHOW · ACESSO PROTEGIDO</div></section></main>;
}
