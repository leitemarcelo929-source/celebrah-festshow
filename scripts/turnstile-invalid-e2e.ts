// Teste isolado do caminho de rejeição do Turnstile.
// O workflow executa este arquivo com a chave oficial Cloudflare que sempre falha.

import { createClient } from "npm:@supabase/supabase-js@2.120.0";

const apiUrl = Deno.env.get("API_URL");
const anonKey = Deno.env.get("ANON_KEY");
const serviceRoleKey = Deno.env.get("SERVICE_ROLE_KEY");
if (!apiUrl || !anonKey || !serviceRoleKey) {
  throw new Error("Variáveis do Supabase local ausentes.");
}

const admin = createClient(apiUrl, serviceRoleKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});
const auth = createClient(apiUrl, anonKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

const email = `turnstile-negative-${crypto.randomUUID()}@example.invalid`;
const password = `Test-${crypto.randomUUID()}-Aa9!`;
const { data: created, error: createError } = await admin.auth.admin.createUser({
  email,
  password,
  email_confirm: true,
});
if (createError || !created.user) {
  throw new Error("Não foi possível preparar usuário local de teste.");
}

const { data: session, error: signInError } = await auth.auth.signInWithPassword({ email, password });
if (signInError || !session.session) {
  throw new Error("Não foi possível obter sessão local de teste.");
}

const response = await fetch(`${apiUrl}/functions/v1/provision-tenant`, {
  method: "POST",
  headers: {
    apikey: anonKey,
    Authorization: `Bearer ${session.session.access_token}`,
    Origin: "https://celebrah-e2e.example.invalid",
    "Content-Type": "application/json",
  },
  body: JSON.stringify({
    name: "Desafio inválido",
    slug: `turnstile-${crypto.randomUUID().replaceAll("-", "").slice(0, 20)}`,
    turnstile_token: "token-forjado",
  }),
});

if (response.status !== 403) {
  const body = await response.text();
  throw new Error(`Esperado HTTP 403 para token Turnstile inválido; recebido ${response.status}: ${body}`);
}
console.log("PASS token Turnstile inválido retorna 403.");
