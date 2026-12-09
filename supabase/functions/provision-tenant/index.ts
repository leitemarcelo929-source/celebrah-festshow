// CELEBRAH FESTSHOW — criação segura da empresa e do primeiro owner.
// A função exige JWT válido, valida o usuário no Auth e usa a chave privilegiada
// somente no runtime server-side para chamar o RPC restrito a service_role.

import { createClient } from "npm:@supabase/supabase-js@2.120.0";

const allowedOrigin = Deno.env.get("ALLOWED_ORIGIN") ?? "https://leitemarcelo929-source.github.io";
const corsHeaders = {
  "Access-Control-Allow-Origin": allowedOrigin,
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Expose-Headers": "Retry-After",
  "Vary": "Origin",
};

function json(body: unknown, status = 200, extraHeaders: Record<string, string> = {}) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json; charset=utf-8", ...extraHeaders },
  });
}

function slugFromName(name: string): string {
  const slug = name.normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, 48)
    .replace(/-+$/g, "");
  return slug;
}

async function verifyTurnstile(token: string): Promise<"valid" | "invalid" | "unavailable"> {
  const secret = Deno.env.get("TURNSTILE_SECRET_KEY");
  if (!secret) return "unavailable";

  const form = new FormData();
  form.set("secret", secret);
  form.set("response", token);

  try {
    const response = await fetch("https://challenges.cloudflare.com/turnstile/v0/siteverify", {
      method: "POST",
      body: form,
      signal: AbortSignal.timeout(5000),
    });
    if (!response.ok) return "unavailable";

    const result = await response.json();
    if (result?.success !== true) return "invalid";

    const expectedHostname = Deno.env.get("TURNSTILE_EXPECTED_HOSTNAME");
    if (expectedHostname && result.hostname !== expectedHostname) return "invalid";

    return "valid";
  } catch {
    // Falha fechada: indisponibilidade externa nunca libera provisionamento.
    return "unavailable";
  }
}

Deno.serve(async (req: Request) => {
  const requestOrigin = req.headers.get("Origin");
  if (requestOrigin && requestOrigin !== allowedOrigin) {
    return json({ error: "Origem não permitida." }, 403);
  }
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Método não permitido." }, 405);

  const authorization = req.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return json({ error: "Autenticação obrigatória." }, 401);
  }

  const url = Deno.env.get("SUPABASE_URL");
  const publishableKey = Deno.env.get("SUPABASE_PUBLISHABLE_KEY") ?? Deno.env.get("SUPABASE_ANON_KEY");
  const secretKey = Deno.env.get("SUPABASE_SECRET_KEY") ?? Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !publishableKey || !secretKey) {
    return json({ error: "Serviço temporariamente indisponível." }, 503);
  }

  let payload: { name?: unknown; slug?: unknown; turnstile_token?: unknown };
  try {
    const raw = await req.text();
    if (raw.length > 4096) return json({ error: "Solicitação inválida." }, 413);
    payload = JSON.parse(raw);
  } catch {
    return json({ error: "Corpo da solicitação inválido." }, 400);
  }

  if (!payload || typeof payload !== "object" || Array.isArray(payload)) {
    return json({ error: "Corpo da solicitação inválido." }, 400);
  }
  if (typeof payload.name !== "string") {
    return json({ error: "Informe o nome da empresa." }, 400);
  }
  const name = payload.name.trim();
  const slug = typeof payload.slug === "string" && payload.slug.trim()
    ? payload.slug.trim().toLowerCase()
    : slugFromName(name);

  if (name.length < 2 || name.length > 120 || slug.length < 3 || slug.length > 48 ||
      !/^[a-z0-9]+(-[a-z0-9]+)*$/.test(slug)) {
    return json({ error: "Nome ou identificador da empresa inválido." }, 400);
  }

  if (typeof payload.turnstile_token !== "string" ||
      payload.turnstile_token.length < 1 || payload.turnstile_token.length > 2048) {
    return json({ error: "Conclua a verificação antirobô." }, 400);
  }

  const authClient = createClient(url, publishableKey, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: authorization } },
  });
  const accessToken = authorization.slice("Bearer ".length).trim();
  const { data: userData, error: authError } = await authClient.auth.getUser(accessToken);
  if (authError || !userData.user) {
    return json({ error: "Sessão inválida ou expirada." }, 401);
  }
  if (!userData.user.email_confirmed_at) {
    return json({ error: "Confirme seu e-mail antes de criar a empresa." }, 403);
  }

  const adminClient = createClient(url, secretKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  // Limite fixo e atômico por usuário; falha fechada se o banco não responder.
  const { data: rateRows, error: rateError } = await adminClient.rpc(
    "check_provisioning_rate_limit",
    { p_user_id: userData.user.id, p_limit: 5, p_window_seconds: 900 },
  );
  const rate = Array.isArray(rateRows) ? rateRows[0] : null;
  if (rateError || !rate || typeof rate.allowed !== "boolean") {
    return json({ error: "Proteção temporariamente indisponível." }, 503);
  }
  if (!rate.allowed) {
    const retryAfter = Number.isInteger(rate.retry_after_seconds)
      ? Math.max(1, rate.retry_after_seconds)
      : 900;
    return json(
      { error: "Muitas tentativas. Aguarde antes de tentar novamente." },
      429,
      { "Retry-After": String(retryAfter) },
    );
  }

  const turnstile = await verifyTurnstile(payload.turnstile_token);
  if (turnstile === "unavailable") {
    return json({ error: "Verificação temporariamente indisponível." }, 503);
  }
  if (turnstile !== "valid") {
    return json({ error: "Verificação antirobô inválida. Tente novamente." }, 403);
  }

  const { data, error } = await adminClient.rpc("provision_tenant_secure", {
    p_user_id: userData.user.id,
    p_name: name,
    p_slug: slug,
  });

  if (error) {
    // Não devolver SQL, detalhes internos, tokens ou dados de outras empresas.
    const status = error.code === "23505" ? 409 : error.code === "P0001" ? 409 : 400;
    return json({ error: status === 409
      ? "Não foi possível criar a empresa. Verifique se o identificador já está em uso."
      : "Não foi possível concluir o cadastro." }, status);
  }

  return json({ data }, 201);
});
