import { useCallback, useState, type FormEvent } from "react";
import type { SupabaseClient } from "@supabase/supabase-js";
import TurnstileChallenge from "./TurnstileChallenge";
import { turnstileSiteKey } from "../lib/supabase";

type Mode = "signin" | "signup" | "recovery";
export default function ClientAuthPage({ client, configured, tokenPresent }: {
  client: SupabaseClient | null; configured: boolean; tokenPresent: boolean;
}) {
  const [mode, setMode] = useState<Mode>("signin");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [confirmation, setConfirmation] = useState("");
  const [captchaToken, setCaptchaToken] = useState("");
  const [captchaReset, setCaptchaReset] = useState(0);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");
  const receiveCaptcha = useCallback((value: string) => setCaptchaToken(value), []);

  function changeMode(next: Mode) {
    setMode(next); setMessage(""); setError(""); setCaptchaToken("");
    setCaptchaReset(value => value + 1); setPassword(""); setConfirmation("");
  }

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setMessage(""); setError("");
    if (!client || !configured) { setError("O acesso seguro ainda não está configurado."); return; }
    if (!turnstileSiteKey || !captchaToken) { setError("Conclua a verificação antirobô para continuar."); return; }
    if (mode !== "recovery" && password.length < 8) { setError("A senha precisa ter pelo menos 8 caracteres."); return; }
    if (mode === "signup" && password !== confirmation) { setError("As senhas informadas não são iguais."); return; }

    setBusy(true);
    try {
      if (mode === "signin") {
        const { error: authError } = await client.auth.signInWithPassword({
          email: email.trim(), password, options: { captchaToken },
        });
        if (authError) throw authError;
        setMessage("Login confirmado. Validando o convite individual…");
      } else if (mode === "signup") {
        const redirectTo = tokenPresent ? window.location.href : `${window.location.origin}/client`;
        const { error: authError } = await client.auth.signUp({
          email: email.trim(), password, options: { captchaToken, emailRedirectTo: redirectTo },
        });
        if (authError) throw authError;
        setMessage("Cadastro iniciado. Confirme seu e-mail pelo link enviado. Depois, volte a este convite para liberar o acesso ao evento.");
        setPassword(""); setConfirmation("");
      } else {
        const { error: authError } = await client.auth.resetPasswordForEmail(email.trim(), {
          captchaToken, redirectTo: `${window.location.origin}/client`,
        });
        if (authError) throw authError;
        setMessage("Se existir uma conta para esse e-mail, você receberá as instruções de recuperação.");
      }
    } catch {
      setError("Não foi possível concluir. Confira o e-mail, a senha e a verificação antirobô.");
    } finally {
      setBusy(false); setCaptchaToken(""); setCaptchaReset(value => value + 1);
    }
  }

  return (
    <main className="auth-screen">
      <section className="auth-card">
        <div className="auth-brand"><span className="brand-mark">C</span><span><strong>CELEBRAH</strong><small>FESTSHOW</small></span></div>
        <div className="auth-eyebrow">PORTAL DO CONTRATANTE</div>
        <h1>{mode === "signin" ? "Acesse sua festa" : mode === "signup" ? "Crie sua conta" : "Recuperar acesso"}</h1>
        <p className="auth-intro">{mode === "signin"
          ? "Entre com o e-mail informado na contratação para administrar seu evento."
          : mode === "signup"
            ? "Crie sua conta usando o mesmo e-mail cadastrado pela equipe CELEBRAH."
            : "Informe seu e-mail para receber as instruções de recuperação."}</p>
        {tokenPresent && mode !== "recovery" && <div className="auth-warning"><strong>Convite individual</strong><p>Este link é pessoal e só pode ser aceito pela conta do e-mail associado à contratação.</p></div>}
        {!configured && <div className="auth-warning"><strong>Integração em preparação</strong><p>O portal está sendo construído em ambiente local. Nenhuma conta será criada até a conexão segura estar configurada e testada.</p></div>}
        {configured && !turnstileSiteKey && <div className="auth-warning"><strong>Proteção antirobô pendente</strong><p>Login e cadastro ficam bloqueados enquanto o Turnstile não estiver configurado.</p></div>}
        <form onSubmit={submit}>
          <label htmlFor="client-auth-email">E-mail</label>
          <input id="client-auth-email" type="email" autoComplete="email" required value={email}
            onChange={e => setEmail(e.target.value)} placeholder="seu@email.com" disabled={!configured || busy} />
          {mode !== "recovery" && <>
            <label htmlFor="client-auth-password">Senha</label>
            <input id="client-auth-password" type="password" autoComplete={mode === "signin" ? "current-password" : "new-password"}
              required minLength={8} value={password} onChange={e => setPassword(e.target.value)}
              placeholder="Mínimo de 8 caracteres" disabled={!configured || busy} />
          </>}
          {mode === "signup" && <>
            <label htmlFor="client-auth-confirm">Confirme a senha</label>
            <input id="client-auth-confirm" type="password" autoComplete="new-password" required minLength={8}
              value={confirmation} onChange={e => setConfirmation(e.target.value)}
              placeholder="Digite a senha novamente" disabled={!configured || busy} />
          </>}
          {configured && <TurnstileChallenge key={captchaReset} onToken={receiveCaptcha} />}
          {error && <div className="auth-error" role="alert">{error}</div>}
          {message && <div className="auth-success" role="status">{message}</div>}
          <button className="auth-submit" type="submit" disabled={!configured || !turnstileSiteKey || !captchaToken || busy}>
            {busy ? "Aguarde…" : mode === "signin" ? "Entrar" : mode === "signup" ? "Criar conta" : "Enviar instruções"}
          </button>
        </form>
        <div className="auth-links">
          {mode === "signin" && <>
            <button type="button" onClick={() => changeMode("recovery")}>Esqueci minha senha</button>
            <span>Não tem conta? <button type="button" onClick={() => changeMode("signup")}>Criar conta</button></span>
          </>}
          {mode === "signup" && <span>Já tem conta? <button type="button" onClick={() => changeMode("signin")}>Entrar</button></span>}
          {mode === "recovery" && <button type="button" onClick={() => changeMode("signin")}>Voltar para o acesso</button>}
        </div>
        <div className="auth-footer">CELEBRAH FESTSHOW · PORTAL INDIVIDUAL</div>
      </section>
    </main>
  );
}
