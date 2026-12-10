import { useEffect, useRef, useState } from "react";
import { turnstileSiteKey } from "../lib/supabase";

type Props = { onToken: (token: string) => void };

export default function TurnstileChallenge({ onToken }: Props) {
  const containerRef = useRef<HTMLDivElement>(null);
  const widgetIdRef = useRef<string | null>(null);
  const [available, setAvailable] = useState(false);

  useEffect(() => {
    if (!turnstileSiteKey || !containerRef.current) return;
    let cancelled = false;
    const mount = () => {
      if (cancelled || !window.turnstile || !containerRef.current || widgetIdRef.current) return;
      widgetIdRef.current = window.turnstile.render(containerRef.current, {
        sitekey: turnstileSiteKey,
        theme: "dark",
        callback: (token) => { setAvailable(true); onToken(token); },
        "expired-callback": () => { setAvailable(false); onToken(""); },
        "error-callback": () => { setAvailable(false); onToken(""); }
      });
    };
    let script = document.querySelector<HTMLScriptElement>("#celebrah-turnstile-script");
    if (!script) {
      script = document.createElement("script");
      script.id = "celebrah-turnstile-script";
      script.src = "https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit";
      script.async = true;
      script.defer = true;
      document.head.appendChild(script);
    }
    script.addEventListener("load", mount);
    mount();
    return () => {
      cancelled = true;
      script?.removeEventListener("load", mount);
      if (widgetIdRef.current && window.turnstile) window.turnstile.remove(widgetIdRef.current);
      widgetIdRef.current = null;
    };
  }, [onToken]);

  if (!turnstileSiteKey) {
    return <div className="captcha-unavailable" role="status">Proteção antirobô ainda não configurada. O acesso ficará bloqueado até configurarmos a chave pública do Turnstile.</div>;
  }
  return <div className="captcha-wrap"><div ref={containerRef} /><span className="captcha-caption">{available ? "Verificação concluída" : "Conclua a verificação de segurança"}</span></div>;
}
