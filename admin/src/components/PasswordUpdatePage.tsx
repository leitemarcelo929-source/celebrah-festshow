import { useState, type FormEvent } from "react";
import type { SupabaseClient } from "@supabase/supabase-js";

export default function PasswordUpdatePage({ client }: { client: SupabaseClient }) {
  const [password, setPassword] = useState("");
  const [confirmation, setConfirmation] = useState("");
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setError(""); setMessage("");
    if (password.length < 8) { setError("A senha precisa ter pelo menos 8 caracteres."); return; }
    if (password !== confirmation) { setError("As senhas informadas não são iguais."); return; }
    setBusy(true);
    try {
      const { error: updateError } = await client.auth.updateUser({ password });
      if (updateError) throw updateError;
      setMessage("Senha atualizada com sucesso. Saia da sessão para entrar novamente com a nova senha.");
      setPassword(""); setConfirmation("");
    } catch {
      setError("Não foi possível atualizar a senha. Solicite um novo link de recuperação e tente novamente.");
    } finally { setBusy(false); }
  }

  return <main className="auth-screen"><section className="auth-card"><div className="auth-brand"><span className="brand-mark">C</span><span><strong>CELEBRAH</strong><small>FESTSHOW</small></span></div><div className="auth-eyebrow">RECUPERAÇÃO SEGURA</div><h1>Escolha uma nova senha</h1><p className="auth-intro">Crie uma senha nova para proteger sua conta.</p><form onSubmit={submit}><label htmlFor="new-password">Nova senha</label><input id="new-password" type="password" autoComplete="new-password" minLength={8} required value={password} onChange={e => setPassword(e.target.value)} disabled={busy} /><label htmlFor="confirm-new-password">Confirme a nova senha</label><input id="confirm-new-password" type="password" autoComplete="new-password" minLength={8} required value={confirmation} onChange={e => setConfirmation(e.target.value)} disabled={busy} />{error && <div className="auth-error" role="alert">{error}</div>}{message && <div className="auth-success" role="status">{message}</div>}<button className="auth-submit" type="submit" disabled={busy || Boolean(message)}>{busy ? "Atualizando…" : "Atualizar senha"}</button></form>{message && <button className="auth-submit" type="button" onClick={() => client.auth.signOut()}>Sair e voltar ao acesso</button>}<div className="auth-footer">CELEBRAH FESTSHOW · RECUPERAÇÃO DE CONTA</div></section></main>;
}
