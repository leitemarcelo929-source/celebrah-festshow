import { useCallback, useState, type FormEvent } from "react";
import type { SupabaseClient } from "@supabase/supabase-js";
import TurnstileChallenge from "./TurnstileChallenge";
import { turnstileSiteKey } from "../lib/supabase";

type Mode = "signin" | "signup" | "recovery";
type Props = { client: SupabaseClient | null; configured: boolean };

export default function AuthPage({ client, configured }: Props) {
  const [mode, setMode] = useState<Mode>("signin");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [confirmation, setConfirmation] = useState("");
  const [captchaToken, setCaptchaToken] = useState("");
  const [captchaReset, setCaptchaReset] = useState(0);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");

  const receiveCaptcha = useCallback((token: string) => setCaptchaToken(token), []);
  const changeMode = (next: Mode) => {
    setMode(next); setMessage(""); setError(""); setCaptchaToken(""); setCaptchaReset(value => value + 1); setPassword(""); setConfirmation("");
  };

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setMessage(""); setError("");
    if (!client || !configured) { setError("A conexão segura ainda não foi configurada. Nenhuma conta pode ser criada neste momento."); return; }
    if (!turnstileSiteKey || !captchaToken) { setError("Conclua a verificação antirobô antes de continuar."); return; }
    if (mode !== "recovery" && password.length < 8) { setError("A senha precisa ter pelo menos 8 caracteres."); return; }
    if (mode === "signup" && password !== confirmation) { setError("As senhas informadas não são iguais."); return; }

    setBusy(true);
    try {
      if (mode === "signin") {
        const { error: authError } = await client.auth.signInWithPassword({
          email: email.trim(), password, options: { captchaToken }
        });
        if (authError) throw authError;
        setMessage("Acesso confirmado. Verificando a autorização do espaço de trabalho…");
      } else if (mode === "signup") {
        const { error: authError } = await client.auth.signUp({
          email: email.trim(), password,
          options: { captchaToken, emailRedirectTo: window.location.origin }
        });
        if (authError) throw authError;
        setMessage("Solicitação de cadastro enviada. Confira seu e-mail para confirmar a conta. O acesso ao painel só será liberado após a validação do vínculo com a CELEBRAH.");
        setPassword(""); setConfirmation("");
      } else {
        const { error: authError } = await client.auth.resetPasswordForEmail(email.trim(), {
          captchaToken, redirectTo: window.location.origin
        });
        if (authError) throw authError;
        setMessage("Se houver uma conta associada a esse e-mail, você receberá as instruções para redefinir a senha.");
      }
    } catch {
      setError("Não foi possível concluir. Confira os dados, tente novamente e verifique se a proteção antirobô está ativa.");
    } finally {
      setBusy(false);
      setCaptchaToken("");
      setCaptchaReset(value => value + 1);
    }
  }

  return (
    <main className="auth-screen">
      <section className="auth-card">
        <div className="auth-brand"><span className="brand-mark">C</span><span><strong>CELEBRAH</strong><small>FESTSHOW</small></span></div>
        <div className="auth-eyebrow">ÁREA SEGURA</div>
        <h1>{mode === "signin" ? "Acesse sua conta" : mode === "signup" ? "Crie sua conta" : "Recuperar acesso"}</h1>
        <p className="auth-intro">{mode === "signin" ? "Entre para continuar no ambiente CELEBRAH." : mode === "signup" ? "Cadastre seu e-mail para iniciar a criação da conta." : "Informe seu e-mail para receber as instruções de recuperação."}</p>

        {!configured && <div className="auth-warning" role="status"><strong>Integração ainda não configurada</strong><p>Esta etapa está sendo preparada em ambiente local. Nenhum cadastro, login ou envio de e-mail será realizado até a conexão segura ser configurada e testada.</p></div>}
        {mode === "signup" && <div className="auth-warning" role="note"><strong>Cadastro interno de desenvolvimento</strong><p>Este formulário não é o portal do cliente. Não envie este endereço a quem contratou uma festa; o acesso individual por evento ainda será construído.</p></div>}
        {configured && !turnstileSiteKey && <div className="auth-warning" role="status"><strong>Proteção antirobô pendente</strong><p>O cadastro e o acesso ficam bloqueados até a configuração do Turnstile. Não vamos desativar essa proteção para facilitar os testes.</p></div>}

        <form onSubmit={submit}>
          <label htmlFor="auth-email">E-mail</label>
          <input id="auth-email" type="email" autoComplete="email" required value={email} onChange={e => setEmail(e.target.value)} placeholder="seu@email.com" disabled={!configured || busy} />
          {mode !== "recovery" && <><label htmlFor="auth-password">Senha</label><input id="auth-password" type="password" autoComplete={mode === "signin" ? "current-password" : "new-password"} required minLength={8} value={password} onChange={e => setPassword(e.target.value)} placeholder="Mínimo de 8 caracteres" disabled={!configured || busy} /></>}
          {mode === "signup" && <><label htmlFor="auth-confirm">Confirme a senha</label><input id="auth-confirm" type="password" autoComplete="new-password" required minLength={8} value={confirmation} onChange={e => setConfirmation(e.target.value)} placeholder="Digite a senha novamente" disabled={!configured || busy} /></>}
          {configured && <TurnstileChallenge key={captchaReset} onToken={receiveCaptcha} />}
          {error && <div className="auth-error" role="alert">{error}</div>}
          {message && <div className="auth-success" role="status">{message}</div>}
          <button className="auth-submit" type="submit" disabled={!configured || !turnstileSiteKey || !captchaToken || busy}>{busy ? "Aguarde…" : mode === "signin" ? "Entrar" : mode === "signup" ? "Criar conta" : "Enviar instruções"}</button>
        </form>

        <div className="auth-links">
          {mode === "signin" && <><button type="button" onClick={() => changeMode("recovery")}>Esqueci minha senha</button><span>Não tem conta? <button type="button" onClick={() => changeMode("signup")}>Criar conta</button></span></>}
          {mode === "signup" && <span>Já tem conta? <button type="button" onClick={() => changeMode("signin")}>Entrar</button></span>}
          {mode === "recovery" && <button type="button" onClick={() => changeMode("signin")}>Voltar para o acesso</button>}
        </div>
        <a className="preview-link" href="/?preview=1">Visualizar somente o layout demonstrativo</a>
        <div className="auth-footer">CELEBRAH FESTSHOW · AMBIENTE EM CONSTRUÇÃO</div>
      </section>
    </main>
  );
}
