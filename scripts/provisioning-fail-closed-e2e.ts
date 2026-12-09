// CELEBRAH — comprova fail-closed quando o RPC do limitador está indisponível.
// O workflow revoga temporariamente EXECUTE apenas no Supabase local descartável.
import { createClient } from "npm:@supabase/supabase-js@2.120.0";

const apiUrl = Deno.env.get("API_URL");
const anonKey = Deno.env.get("ANON_KEY");
const serviceRoleKey = Deno.env.get("SERVICE_ROLE_KEY");
if (!apiUrl || !anonKey || !serviceRoleKey) throw new Error("Variáveis locais ausentes.");

const origin = "https://celebrah-e2e.example.invalid";
const endpoint = `${apiUrl}/functions/v1/provision-tenant`;
const admin = createClient(apiUrl, serviceRoleKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});
const auth = createClient(apiUrl, anonKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

const email = `fail-closed-${crypto.randomUUID()}@example.invalid`;
const password = `FailClosed-${crypto.randomUUID()}-Aa9!`;
const { data: createdUser, error: createError } = await admin.auth.admin.createUser({
  email, password, email_confirm: true,
});
if (createError || !createdUser.user) throw new Error("Falha ao criar usuário local de teste.");

try {
  const { data: session, error: signInError } = await auth.auth.signInWithPassword({ email, password });
  if (signInError || !session.session) throw new Error("Falha ao autenticar usuário local de teste.");

  const response = await fetch(endpoint, {
    method: "POST",
    headers: {
      apikey: anonKey,
      Authorization: `Bearer ${session.session.access_token}`,
      Origin: origin,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      name: "Teste fail closed",
      slug: `fail-${crypto.randomUUID().replaceAll("-", "").slice(0, 20)}`,
      turnstile_token: "XXXX.DUMMY.TOKEN.XXXX",
    }),
  });

  const body = await response.json().catch(() => ({}));
  if (response.status !== 503) {
    throw new Error(`Esperado HTTP 503 quando o RPC está indisponível; recebido ${response.status}.`);
  }
  if (body?.error !== "Proteção temporariamente indisponível.") {
    throw new Error("Resposta 503 não corresponde à mensagem segura esperada.");
  }
  console.log("PASS RPC do limitador indisponível retorna HTTP 503 e bloqueia o provisionamento.");
} finally {
  await admin.auth.admin.deleteUser(createdUser.user.id);
}

console.log("Resultado fail-closed E2E: 1/1 verificação aprovada.");
