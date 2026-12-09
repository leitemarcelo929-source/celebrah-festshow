// CELEBRAH — teste HTTP de concorrência e limite por usuário.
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

function check(condition: boolean, label: string) {
  if (!condition) throw new Error(`Falha rate limit E2E: ${label}`);
  console.log(`PASS ${label}`);
}

const email = `rate-limit-${crypto.randomUUID()}@example.invalid`;
const password = `RateLimit-${crypto.randomUUID()}-Aa9!`;
const { data: createdUser, error: createError } = await admin.auth.admin.createUser({
  email, password, email_confirm: true,
});
if (createError || !createdUser.user) throw new Error("Falha ao criar usuário local de teste.");

const { data: session, error: signInError } = await auth.auth.signInWithPassword({ email, password });
if (signInError || !session.session) throw new Error("Falha ao autenticar usuário local de teste.");

const slug = `rate-${crypto.randomUUID().replaceAll("-", "").slice(0, 20)}`;
const responses = await Promise.all(Array.from({ length: 8 }, async () => {
  return await fetch(endpoint, {
    method: "POST",
    headers: {
      apikey: anonKey,
      Authorization: `Bearer ${session.session!.access_token}`,
      Origin: origin,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      name: "Rate limit concorrente",
      slug,
      turnstile_token: "XXXX.DUMMY.TOKEN.XXXX",
    }),
  });
}));

const statuses = responses.map((response) => response.status);
const limited = responses.filter((response) => response.status === 429);
const admitted = responses.filter((response) => response.status !== 429);
check(limited.length === 3, "8 chamadas simultâneas bloqueiam exatamente 3 após o limite de 5");
check(admitted.length === 5, "somente 5 chamadas concorrentes passam pelo limitador");
check(admitted.every((response) => response.status === 201 || response.status === 409),
  `as 5 chamadas permitidas chegam ao provisionamento sem erro inesperado (${statuses.join(",")})`);
check(limited.every((response) => {
  const retry = Number(response.headers.get("Retry-After"));
  return Number.isInteger(retry) && retry > 0;
}), "todas as respostas 429 informam Retry-After positivo");

console.log("Resultado rate limit E2E: 4/4 verificações aprovadas.");
