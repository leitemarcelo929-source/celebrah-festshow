// CELEBRAH — testes HTTP ponta a ponta do provisionamento.
// Executar somente contra Supabase local descartável iniciado pelo CI.

import { createClient } from "npm:@supabase/supabase-js@2.120.0";
import { SignJWT } from "npm:jose@5.9.6";

const apiUrl = Deno.env.get("API_URL");
const anonKey = Deno.env.get("ANON_KEY");
const serviceRoleKey = Deno.env.get("SERVICE_ROLE_KEY");
const jwtSecret = Deno.env.get("JWT_SECRET");
if (!apiUrl || !anonKey || !serviceRoleKey || !jwtSecret) {
  throw new Error("Variáveis do Supabase local ausentes.");
}

const endpoint = `${apiUrl}/functions/v1/provision-tenant`;
const allowedOrigin = "https://celebrah-e2e.example.invalid";
const admin = createClient(apiUrl, serviceRoleKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});
const publicAuth = createClient(apiUrl, anonKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

let assertions = 0;
function check(condition: boolean, label: string) {
  assertions++;
  if (!condition) throw new Error(`Falha E2E #${assertions}: ${label}`);
  console.log(`PASS ${label}`);
}

async function call(
  method: string,
  options: { token?: string; origin?: string; body?: string; skipTurnstile?: boolean; preflight?: boolean } = {},
): Promise<Response> {
  const headers = new Headers({ apikey: anonKey! });
  if (options.token) headers.set("Authorization", `Bearer ${options.token}`);
  if (options.origin) headers.set("Origin", options.origin);
  if (options.preflight) {
    headers.set("Access-Control-Request-Method", "POST");
    headers.set("Access-Control-Request-Headers", "authorization, apikey, content-type");
  }
  if (options.body !== undefined) headers.set("Content-Type", "application/json");
  let body = options.body;
  if (body !== undefined && !options.skipTurnstile) {
    try {
      const parsed = JSON.parse(body);
      if (parsed && typeof parsed === "object" && !Array.isArray(parsed) &&
          !("turnstile_token" in parsed)) {
        parsed.turnstile_token = "XXXX.DUMMY.TOKEN.XXXX";
        body = JSON.stringify(parsed);
      }
    } catch {
      // Mantém JSON inválido para testar a rejeição do parser.
    }
  }
  return await fetch(endpoint, {
    method,
    headers,
    body,
  });
}

async function createTestUser(confirmed: boolean) {
  const email = `e2e-${crypto.randomUUID()}@example.invalid`;
  const password = `E2e-${crypto.randomUUID()}-Aa9!`;
  const { data, error } = await admin.auth.admin.createUser({
    email,
    password,
    email_confirm: confirmed,
  });
  if (error || !data.user) throw new Error("Não foi possível preparar usuário local de teste.");
  if (!confirmed) {
    // O Auth não emite sessão de senha para e-mail pendente. Assinamos um JWT
    // exclusivamente com o segredo efêmero do Supabase local para exercitar
    // a rejeição da Edge Function após auth.getUser validar a identidade.
    const token = await new SignJWT({
      role: "authenticated",
      email,
      app_metadata: { provider: "email", providers: ["email"] },
      user_metadata: {},
      aal: "aal1",
    })
      .setProtectedHeader({ alg: "HS256", typ: "JWT" })
      .setSubject(data.user.id)
      .setIssuer("supabase")
      .setAudience("authenticated")
      .setIssuedAt()
      .setExpirationTime("5m")
      .sign(new TextEncoder().encode(jwtSecret));
    return { user: data.user, token };
  }
  const { data: sessionData, error: signInError } = await publicAuth.auth.signInWithPassword({
    email,
    password,
  });
  if (signInError || !sessionData.session) {
    throw new Error("Não foi possível obter sessão de teste pelo Auth local.");
  }
  return { user: data.user, token: sessionData.session.access_token };
}

try {
  const owner = await createTestUser(true);
  const other = await createTestUser(true);
  const unconfirmed = await createTestUser(false);
  const slug = `e2e-${crypto.randomUUID().replaceAll("-", "").slice(0, 24)}`;
  const pendingSlug = `${slug}-pending`;

  // Preflight realista de navegador. O Kong local pode responder com CORS próprio;
  // a validação de Origin da função é exercitada separadamente no POST abaixo.
  const preflight = await call("OPTIONS", { origin: allowedOrigin, preflight: true });
  console.log("Cabeçalhos do preflight via gateway local:", JSON.stringify(Object.fromEntries(preflight.headers.entries())));
  check(preflight.status === 200, "preflight realista OPTIONS retorna 200");
  check(
    preflight.headers.has("access-control-allow-origin"),
    "gateway local inclui cabeçalho Access-Control-Allow-Origin no preflight",
  );

  const deniedPost = await call("POST", {
    token: owner.token,
    origin: "https://evil.example.invalid",
    body: JSON.stringify({ name: "Origem bloqueada", slug: `${slug}-blocked` }),
  });
  check(deniedPost.status === 403, "POST de origem não permitida retorna 403");

  const wrongMethod = await call("GET", { token: owner.token, origin: allowedOrigin });
  check(wrongMethod.status === 405, "GET retorna 405");

  const noAuth = await call("POST", {
    origin: allowedOrigin,
    body: JSON.stringify({ name: "Sem sessão" }),
  });
  check(noAuth.status === 401, "POST sem token retorna 401");

  const invalidToken = await call("POST", {
    token: "token-invalido",
    origin: allowedOrigin,
    body: JSON.stringify({ name: "Token inválido" }),
  });
  check(invalidToken.status === 401, "JWT inválido retorna 401");

  const missingChallenge = await call("POST", {
    token: owner.token,
    origin: allowedOrigin,
    body: JSON.stringify({ name: "Sem desafio", slug: `${slug}-no-challenge` }),
    skipTurnstile: true,
  });
  check(missingChallenge.status === 400, "token Turnstile ausente retorna 400");

  const unconfirmedResponse = await call("POST", {
    token: unconfirmed.token,
    origin: allowedOrigin,
    body: JSON.stringify({ name: "E-mail pendente", slug: pendingSlug }),
  });
  check(unconfirmedResponse.status === 403, "usuário sem e-mail confirmado retorna 403");
  const { data: pendingTenants, error: pendingTenantError } = await admin
    .from("tenants")
    .select("id")
    .eq("slug", pendingSlug);
  check(!pendingTenantError && pendingTenants?.length === 0, "usuário sem confirmação não cria tenant");

  const malformed = await call("POST", {
    token: owner.token,
    origin: allowedOrigin,
    body: "{json-invalido",
  });
  check(malformed.status === 400, "JSON malformado retorna 400");

  for (const body of ["[]", "null"]) {
    const response = await call("POST", { token: owner.token, origin: allowedOrigin, body });
    check(response.status === 400, `corpo ${body} retorna 400`);
  }

  const missingName = await call("POST", {
    token: owner.token,
    origin: allowedOrigin,
    body: JSON.stringify({ slug: `${slug}-missing` }),
  });
  check(missingName.status === 400, "nome ausente retorna 400");

  const invalidSlug = await call("POST", {
    token: owner.token,
    origin: allowedOrigin,
    body: JSON.stringify({ name: "Nome inválido", slug: "slug com espaços" }),
  });
  check(invalidSlug.status === 400, "slug inválido retorna 400");

  const oversized = await call("POST", {
    token: owner.token,
    origin: allowedOrigin,
    body: JSON.stringify({ name: "Empresa grande", padding: "x".repeat(4200) }),
  });
  check(oversized.status === 413, "corpo acima de 4096 caracteres retorna 413");

  const created = await call("POST", {
    token: owner.token,
    origin: allowedOrigin,
    body: JSON.stringify({ name: "Empresa E2E", slug }),
  });
  check(created.status === 201, "cadastro válido retorna 201");
  console.log("Cabeçalho CORS do POST via gateway local:", created.headers.get("access-control-allow-origin") ?? "ausente");
  const createdBody = await created.json();
  check(createdBody?.data?.role === "owner", "primeiro vínculo retorna papel owner");
  const tenantId = createdBody?.data?.tenant_id;
  check(typeof tenantId === "string", "resposta contém identificador da empresa");

  const duplicate = await call("POST", {
    token: other.token,
    origin: allowedOrigin,
    body: JSON.stringify({ name: "Empresa duplicada", slug }),
  });
  check(duplicate.status === 409, "slug duplicado retorna 409");

  const forgedSlug = `${slug}-forged`;
  const forged = await call("POST", {
    token: owner.token,
    origin: allowedOrigin,
    body: JSON.stringify({
      name: "Empresa identidade forjada",
      slug: forgedSlug,
      user_id: other.user.id,
      role: "admin",
      tenant_id: crypto.randomUUID(),
    }),
  });
  check(forged.status === 201, "campos de identidade enviados pelo cliente são ignorados");
  const forgedData = await forged.json();
  const forgedTenantId = forgedData?.data?.tenant_id;
  check(typeof forgedTenantId === "string", "provisionamento forjado retorna tenant válido");

  const { data: memberships, error: membershipError } = await admin
    .from("memberships")
    .select("user_id, role")
    .eq("tenant_id", forgedTenantId);
  check(!membershipError && memberships?.length === 1, "empresa forjada tem exatamente um membership");
  check(
    memberships?.[0]?.user_id === owner.user.id && memberships?.[0]?.role === "owner",
    "membership pertence ao usuário do JWT e mantém papel owner",
  );

  const { data: ownerMemberships, error: ownerMembershipError } = await admin
    .from("memberships")
    .select("user_id, role")
    .eq("tenant_id", tenantId);
  check(
    !ownerMembershipError && ownerMemberships?.length === 1 &&
      ownerMemberships[0]?.user_id === owner.user.id && ownerMemberships[0]?.role === "owner",
    "tenant válido tem somente o membership owner do usuário autenticado",
  );

  const { data: tenantRows, error: tenantError } = await admin
    .from("tenants")
    .select("id")
    .eq("id", tenantId);
  check(!tenantError && tenantRows?.length === 1, "persistência contém exatamente um tenant válido");

  const { data: auditRows, error: auditError } = await admin
    .from("activity_logs")
    .select("id")
    .eq("tenant_id", tenantId)
    .eq("actor_user_id", owner.user.id)
    .eq("action", "tenant.provisioned");
  check(!auditError && auditRows?.length === 1, "persistência contém exatamente um evento de auditoria");

  const { data: otherMemberships, error: otherMembershipError } = await admin
    .from("memberships")
    .select("id")
    .eq("tenant_id", forgedTenantId)
    .eq("user_id", other.user.id);
  check(!otherMembershipError && otherMemberships?.length === 0, "usuário indicado no corpo não recebe membership");

  console.log(`Resultado E2E: ${assertions}/${assertions} verificações aprovadas.`);
} finally {
  // O banco é descartável e será encerrado pelo workflow; não imprimir tokens ou credenciais.
}
