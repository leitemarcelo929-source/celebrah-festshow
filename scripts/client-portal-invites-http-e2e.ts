// CELEBRAH — HTTP E2E do ciclo de convites no Supabase local descartável.
// Usa somente usuários sintéticos e a chave CAPTCHA oficial de teste da Cloudflare.
import { createClient } from "npm:@supabase/supabase-js@2.120.0";

const apiUrl = Deno.env.get("API_URL");
const anonKey = Deno.env.get("ANON_KEY");
const serviceRoleKey = Deno.env.get("SERVICE_ROLE_KEY");
if (!apiUrl || !anonKey || !serviceRoleKey) throw new Error("Variáveis locais ausentes.");

const captchaToken = "XXXX.DUMMY.TOKEN.XXXX";
const origin = "http://127.0.0.1:54321";
const admin = createClient(apiUrl, serviceRoleKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});
const auth = createClient(apiUrl, anonKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});
let assertions = 0;
function check(condition: boolean, label: string) {
  assertions++;
  if (!condition) throw new Error(`Falha Portal E2E #${assertions}: ${label}`);
  console.log(`PASS ${label}`);
}

async function createIdentity(email: string) {
  const password = `Portal-${crypto.randomUUID()}-Aa9!`;
  const { data, error } = await admin.auth.admin.createUser({
    email, password, email_confirm: true,
  });
  if (error || !data.user) throw new Error("Falha ao criar identidade sintética.");
  const login = await auth.auth.signInWithPassword({
    email, password, options: { captchaToken },
  });
  if (login.error || !login.data.session) throw new Error("Falha ao autenticar identidade sintética.");
  return { id: data.user.id, accessToken: login.data.session.access_token };
}

async function invoke(name: string, token: string | null, body: unknown, requestOrigin = origin) {
  const headers = new Headers({
    apikey: anonKey!,
    "Content-Type": "application/json",
    Origin: requestOrigin,
  });
  if (token) headers.set("Authorization", `Bearer ${token}`);
  const result = await fetch(`${apiUrl}/functions/v1/${name}`, {
    method: "POST", headers, body: JSON.stringify(body),
  });
  const payload = await result.json().catch(() => ({}));
  return { status: result.status, payload };
}

const suffix = crypto.randomUUID();
const staffEmail = `portal-staff-${suffix}@example.invalid`;
const clientEmail = `portal-client-${suffix}@example.invalid`;
const otherEmail = `portal-other-${suffix}@example.invalid`;
let staffId: string | null = null;
let clientId: string | null = null;
let otherId: string | null = null;
let tenantId: string | null = null;

try {
  const staff = await createIdentity(staffEmail);
  staffId = staff.id;
  const client = await createIdentity(clientEmail);
  clientId = client.id;
  const other = await createIdentity(otherEmail);
  otherId = other.id;

  const tenantInsert = await admin.from("tenants").insert({
    name: "Portal E2E", slug: `portal-e2e-${suffix}`,
  }).select("id").single();
  if (tenantInsert.error || !tenantInsert.data) throw new Error("Falha ao criar tenant sintético.");
  tenantId = tenantInsert.data.id;

  const membership = await admin.from("memberships").insert({
    tenant_id: tenantId, user_id: staff.id, role: "owner",
  });
  if (membership.error) throw new Error("Falha ao criar vínculo de equipe.");

  const clientInsert = await admin.from("clients").insert({
    tenant_id: tenantId, full_name: "Cliente Portal E2E", email: clientEmail,
  }).select("id").single();
  if (clientInsert.error || !clientInsert.data) throw new Error("Falha ao criar cliente sintético.");

  const eventInsert = await admin.from("events").insert({
    tenant_id: tenantId, client_id: clientInsert.data.id, title: "Evento Portal E2E",
  }).select("id").single();
  if (eventInsert.error || !eventInsert.data) throw new Error("Falha ao criar evento sintético.");

  const request = {
    tenantId, clientId: clientInsert.data.id, eventId: eventInsert.data.id,
    email: clientEmail, expiresInDays: 7,
  };

  const first = await invoke("create-client-portal-invite", staff.accessToken, request);
  check(first.status === 201 && typeof first.payload.inviteUrl === "string",
    "equipe autorizada gera link de convite");
  const firstToken = new URL(first.payload.inviteUrl).searchParams.get("token") ?? "";
  check(/^[0-9a-f]{64}$/.test(firstToken), "link contém token aleatório de 256 bits");

  const second = await invoke("create-client-portal-invite", staff.accessToken, request);
  check(second.status === 201, "equipe consegue emitir novo link");
  const secondToken = new URL(second.payload.inviteUrl).searchParams.get("token") ?? "";
  check(secondToken !== firstToken, "novo link usa token diferente");
  const stale = await invoke("accept-client-portal-invite", client.accessToken, { token: firstToken });
  check(stale.status === 400, "link anterior é invalidado após reenvio");

  const accepted = await invoke("accept-client-portal-invite", client.accessToken, { token: secondToken });
  check(accepted.status === 200 && accepted.payload.accepted === true,
    "contratante autenticado aceita o convite");
  const retry = await invoke("accept-client-portal-invite", client.accessToken, { token: secondToken });
  check(retry.status === 200 && retry.payload.alreadyAccepted === true,
    "repetição da aceitação é idempotente");

  const revoked = await invoke("revoke-client-portal-access", staff.accessToken, {
    tenantId, eventId: eventInsert.data.id, inviteId: second.payload.inviteId,
  });
  check(revoked.status === 200 && revoked.payload.revoked === true,
    "equipe revoga acesso individual");
  const afterRevoke = await invoke("accept-client-portal-invite", client.accessToken, { token: secondToken });
  check(afterRevoke.status === 400, "convite revogado não pode ser reutilizado");

  const third = await invoke("create-client-portal-invite", staff.accessToken, request);
  check(third.status === 201, "equipe consegue emitir novo convite após revogação");
  const thirdToken = new URL(third.payload.inviteUrl).searchParams.get("token") ?? "";
  const reactivated = await invoke("accept-client-portal-invite", client.accessToken, { token: thirdToken });
  check(reactivated.status === 200, "novo aceite reativa a associação sem duplicá-la");

  const unauthorized = await invoke("create-client-portal-invite", client.accessToken, request);
  check(unauthorized.status === 403, "contratante não pode gerar convites administrativos");

  const wrongEmail = await invoke("accept-client-portal-invite", other.accessToken, { token: thirdToken });
  check(wrongEmail.status === 400, "usuário com e-mail diferente não aceita o convite");

  const blockedOrigin = await invoke("create-client-portal-invite", staff.accessToken, request, "https://attacker.invalid");
  check(blockedOrigin.status === 403, "origem não autorizada é bloqueada");

  console.log(`Resultado Portal Invite HTTP E2E: ${assertions}/14 verificações aprovadas.`);
} finally {
  if (tenantId) await admin.from("tenants").delete().eq("id", tenantId);
  if (staffId) await admin.auth.admin.deleteUser(staffId);
  if (clientId) await admin.auth.admin.deleteUser(clientId);
  if (otherId) await admin.auth.admin.deleteUser(otherId);
}
