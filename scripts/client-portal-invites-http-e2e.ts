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

async function attachPaidPackageOrder(tenantId: string, clientId: string, eventId: string) {
  const packageResult = await admin.from("service_packages").update({ status: "active" }).eq("code", "ESSENCIAL").select("id").single();
  if (packageResult.error || !packageResult.data) throw new Error("Pacote sintético ausente.");
  const orderId = crypto.randomUUID();
  const order = await admin.from("orders").insert({
    id: orderId, tenant_id: tenantId, client_id: clientId, event_id: eventId,
    status: "draft", subtotal_cents: 0, total_cents: 0, currency: "BRL",
  });
  if (order.error) throw new Error("Falha ao criar pedido sintético pago.");
  const item = await admin.from("order_items").insert({
    tenant_id: tenantId, order_id: orderId, package_id: packageResult.data.id,
    item_name_snapshot: "Essencial QA", quantity: 1,
    unit_price_cents: 20000, total_price_cents: 20000,
  });
  if (item.error) throw new Error("Falha ao criar item sintético do pacote.");
  const paid = await admin.from("orders").update({ status: "paid" }).eq("tenant_id", tenantId).eq("id", orderId);
  if (paid.error) throw new Error("Falha ao marcar pedido sintético como pago.");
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
let otherStaffId: string | null = null;
let tenantId: string | null = null;
let tenantBId: string | null = null;

try {
  const staff = await createIdentity(staffEmail);
  staffId = staff.id;
  const client = await createIdentity(clientEmail);
  clientId = client.id;
  const other = await createIdentity(otherEmail);
  otherId = other.id;
  const otherStaff = await createIdentity(`portal-staff-b-${suffix}@example.invalid`);
  otherStaffId = otherStaff.id;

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
  await attachPaidPackageOrder(tenantId!, clientInsert.data.id, eventInsert.data.id);

  const secondEventInsert = await admin.from("events").insert({
    tenant_id: tenantId, client_id: clientInsert.data.id, title: "Outro Evento Portal E2E",
  }).select("id").single();
  if (secondEventInsert.error || !secondEventInsert.data) throw new Error("Falha ao criar segundo evento sintético.");

  const tenantBInsert = await admin.from("tenants").insert({
    name: "Portal E2E Empresa B", slug: `portal-e2e-b-${suffix}`,
  }).select("id").single();
  if (tenantBInsert.error || !tenantBInsert.data) throw new Error("Falha ao criar segundo tenant sintético.");
  tenantBId = tenantBInsert.data.id;
  const membershipB = await admin.from("memberships").insert({
    tenant_id: tenantBId, user_id: otherStaff.id, role: "owner",
  });
  if (membershipB.error) throw new Error("Falha ao criar vínculo de equipe B.");
  const clientBInsert = await admin.from("clients").insert({
    tenant_id: tenantBId, full_name: "Cliente Portal Empresa B", email: otherEmail,
  }).select("id").single();
  if (clientBInsert.error || !clientBInsert.data) throw new Error("Falha ao criar cliente B.");
  const eventBInsert = await admin.from("events").insert({
    tenant_id: tenantBId, client_id: clientBInsert.data.id, title: "Evento Empresa B",
  }).select("id").single();
  if (eventBInsert.error || !eventBInsert.data) throw new Error("Falha ao criar evento B.");
  await attachPaidPackageOrder(tenantBId!, clientBInsert.data.id, eventBInsert.data.id);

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
  const eventOverview = await invoke("client-portal-event", client.accessToken, {});
  check(eventOverview.status === 200 && eventOverview.payload.events.length === 1 &&
    eventOverview.payload.events[0].event_id === eventInsert.data.id,
    "portal lista somente o evento explicitamente autorizado");
  const inviteB = await invoke("create-client-portal-invite", otherStaff.accessToken, {
    tenantId: tenantBId, clientId: clientBInsert.data.id, eventId: eventBInsert.data.id,
    email: otherEmail, expiresInDays: 7,
  });
  check(inviteB.status === 201, "equipe da empresa B gera convite próprio");
  const tokenB = new URL(inviteB.payload.inviteUrl).searchParams.get("token") ?? "";
  const acceptB = await invoke("accept-client-portal-invite", other.accessToken, { token: tokenB });
  check(acceptB.status === 200, "cliente da empresa B aceita somente o próprio convite");
  const overviewB = await invoke("client-portal-event", other.accessToken, {});
  check(overviewB.status === 200 && overviewB.payload.events.length === 1 &&
    overviewB.payload.events[0].event_id === eventBInsert.data.id,
    "cliente B visualiza exclusivamente o evento da empresa B");
  const clientReadsB = await invoke("client-portal-event", client.accessToken, { eventId: eventBInsert.data.id });
  check(clientReadsB.status === 404, "cliente A não consulta evento da empresa B");
  const clientBReadsA = await invoke("client-portal-event", other.accessToken, { eventId: eventInsert.data.id });
  check(clientBReadsA.status === 404, "cliente B não consulta evento da empresa A");
  const guestB = await invoke("client-portal-guests", other.accessToken, {
    action: "create", eventId: eventBInsert.data.id, fullName: "Convidado Empresa B",
  });
  check(guestB.status === 201, "cliente B administra convidado do próprio evento");
  const guestBId = guestB.payload.guest.guest_id;
  const clientListsBGuests = await invoke("client-portal-guests", client.accessToken, {
    action: "list", eventId: eventBInsert.data.id,
  });
  check(clientListsBGuests.status === 404, "cliente A não consulta convidados da empresa B");
  const clientEditsBGuest = await invoke("client-portal-guests", client.accessToken, {
    action: "update", eventId: eventBInsert.data.id, guestId: guestBId, fullName: "Alteração indevida",
  });
  check(clientEditsBGuest.status === 404, "cliente A não edita convidado da empresa B");
  const clientDeletesBGuest = await invoke("client-portal-guests", client.accessToken, {
    action: "delete", eventId: eventBInsert.data.id, guestId: guestBId,
  });
  check(clientDeletesBGuest.status === 404, "cliente A não exclui convidado da empresa B");
  const clientBListsAGuests = await invoke("client-portal-guests", other.accessToken, {
    action: "list", eventId: eventInsert.data.id,
  });
  check(clientBListsAGuests.status === 404, "cliente B não consulta convidados da empresa A");
  check(!JSON.stringify(eventOverview.payload).includes("internal_notes"),
    "resposta do portal não contém observações internas");
  const otherEvent = await invoke("client-portal-event", client.accessToken, { eventId: secondEventInsert.data.id });
  check(otherEvent.status === 404, "cliente não consulta outro evento do mesmo cadastro");

  const guestList = await invoke("client-portal-guests", client.accessToken, {
    action: "list", eventId: eventInsert.data.id,
  });
  check(guestList.status === 200 && guestList.payload.guests.length === 0,
    "contratante consulta a lista de convidados do próprio evento");
  const guestCreate = await invoke("client-portal-guests", client.accessToken, {
    action: "create", eventId: eventInsert.data.id, fullName: "Ana E2E",
    phone: "(21) 99999-0000", email: "ana@example.invalid", rsvp: "confirmed", notes: "não permitido",
  });
  check(guestCreate.status === 201 && guestCreate.payload.guest.rsvp === "pending",
    "criação aceita somente dados de contato e mantém RSVP pendente");
  const guestId = guestCreate.payload.guest.guest_id;
  const guestUpdate = await invoke("client-portal-guests", client.accessToken, {
    action: "update", eventId: eventInsert.data.id, guestId,
    fullName: "Ana E2E Atualizada", phone: "(21) 98888-0000",
    email: "ana.updated@example.invalid", rsvp: "declined",
  });
  check(guestUpdate.status === 200 && guestUpdate.payload.guest.rsvp === "pending",
    "edição de contato não permite adulterar RSVP");
  const guestDelete = await invoke("client-portal-guests", client.accessToken, {
    action: "delete", eventId: eventInsert.data.id, guestId,
  });
  check(guestDelete.status === 200 && guestDelete.payload.deleted === true,
    "contratante exclui convidado do próprio evento");
  const afterDelete = await invoke("client-portal-guests", client.accessToken, {
    action: "list", eventId: eventInsert.data.id,
  });
  check(afterDelete.status === 200 && afterDelete.payload.guests.length === 0,
    "lista reflete a exclusão do convidado");
  const guestOtherEvent = await invoke("client-portal-guests", client.accessToken, {
    action: "list", eventId: secondEventInsert.data.id,
  });
  check(guestOtherEvent.status === 404, "CRUD de convidados não atravessa o limite do evento");

  // E2E HTTP da solicitação, aprovação interna e ativação de adicionais cumulativos.
  const fillTo = async (target: number, prefix: string) => {
    const rows = Array.from({ length: target }, (_, index) => ({
      tenant_id: tenantId!, event_id: eventInsert.data.id,
      full_name: `${prefix} ${index + 1}`, party_size: 1,
    }));
    const inserted = await admin.from("guests").insert(rows);
    if (inserted.error) throw new Error(`Falha ao preencher convidados para E2E: ${inserted.error.message}`);
  };
  const addonList = await invoke("client-portal-guests", client.accessToken, {
    action: "list", eventId: eventInsert.data.id,
  });
  check(addonList.status === 200 && addonList.payload.entitlement.total_limit === 120,
    "portal informa o limite inicial de 120 convidados");
  await fillTo(120, "Capacidade HTTP");
  const blocked121 = await invoke("client-portal-guests", client.accessToken, {
    action: "create", eventId: eventInsert.data.id, fullName: "Convidado 121 HTTP",
  });
  check(blocked121.status === 409 && blocked121.payload.error === "guest_limit_reached",
    "API bloqueia o convidado 121 antes da contratação adicional");

  const obsoleteBlock20 = await invoke("client-portal-guests", client.accessToken, {
    action: "request_addon", eventId: eventInsert.data.id, blockSize: 20,
  });
  check(obsoleteBlock20.status === 400 && obsoleteBlock20.payload.error === "invalid_guest_addon_size",
    "API rejeita o bloco antigo de 20 convidados");

  const request30 = await invoke("client-portal-guests", client.accessToken, {
    action: "request_addon", eventId: eventInsert.data.id, blockSize: 30,
  });
  check(request30.status === 201 && request30.payload.addon.calculated_price_cents === 6000,
    "contratante solicita +30 pelo valor proporcional sem desconto");
  const clientQueue = await invoke("manage-client-guest-addons", client.accessToken, { action: "list" });
  check(clientQueue.status === 403, "contratante não acessa a fila interna de adicionais");
  const staffQueue30 = await invoke("manage-client-guest-addons", staff.accessToken, { action: "list" });
  check(staffQueue30.status === 200 && staffQueue30.payload.requests.length === 1,
    "equipe autorizada visualiza solicitação pendente");
  const activate30 = await invoke("manage-client-guest-addons", staff.accessToken, {
    action: "activate", tenantId, eventId: eventInsert.data.id,
    addonId: request30.payload.addon.addon_id,
  });
  check(activate30.status === 200 && activate30.payload.activated === true,
    "equipe confirma contratação e ativa bloco de 30 pela API interna");
  const after30 = await invoke("client-portal-guests", client.accessToken, {
    action: "list", eventId: eventInsert.data.id,
  });
  check(after30.status === 200 && after30.payload.entitlement.total_limit === 150,
    "portal libera exatamente 150 vagas após ativação do bloco de 30");
  const guest121 = await invoke("client-portal-guests", client.accessToken, {
    action: "create", eventId: eventInsert.data.id, fullName: "Convidado 121 HTTP",
  });
  check(guest121.status === 201, "cadastro do convidado 121 é liberado após ativação");
  await fillTo(29, "Complemento até 150");
  const request50 = await invoke("client-portal-guests", client.accessToken, {
    action: "request_addon", eventId: eventInsert.data.id, blockSize: 50,
  });
  check(request50.status === 201 && request50.payload.addon.calculated_price_cents === 8500,
    "contratante solicita +50 com desconto de 15%");
  const activate50 = await invoke("manage-client-guest-addons", staff.accessToken, {
    action: "activate", tenantId, eventId: eventInsert.data.id,
    addonId: request50.payload.addon.addon_id,
  });
  check(activate50.status === 200, "equipe ativa segundo adicional de forma cumulativa");
  const after50 = await invoke("client-portal-guests", client.accessToken, {
    action: "list", eventId: eventInsert.data.id,
  });
  check(after50.status === 200 && after50.payload.entitlement.total_limit === 200,
    "limite soma os blocos ativos e chega a 200 convidados");
  await fillTo(50, "Complemento até 200");
  const request100 = await invoke("client-portal-guests", client.accessToken, {
    action: "request_addon", eventId: eventInsert.data.id, blockSize: 100,
  });
  check(request100.status === 201 && request100.payload.addon.calculated_price_cents === 14000,
    "contratante solicita +100 com desconto de 30%");
  const activate100 = await invoke("manage-client-guest-addons", staff.accessToken, {
    action: "activate", tenantId, eventId: eventInsert.data.id,
    addonId: request100.payload.addon.addon_id,
  });
  check(activate100.status === 200, "equipe ativa terceiro adicional de forma cumulativa");
  const after100 = await invoke("client-portal-guests", client.accessToken, {
    action: "list", eventId: eventInsert.data.id,
  });
  check(after100.status === 200 && after100.payload.entitlement.total_limit === 300,
    "limite soma os adicionais ativos e chega a 300 convidados");

  await fillTo(100, "Complemento até 300");
  const request500 = await invoke("client-portal-guests", client.accessToken, {
    action: "request_addon", eventId: eventInsert.data.id, blockSize: 500,
  });
  check(request500.status === 201 && request500.payload.addon.calculated_price_cents === 70000,
    "contratante solicita +500 com desconto de 30%, sem teto de capacidade");
  const activate500 = await invoke("manage-client-guest-addons", staff.accessToken, {
    action: "activate", tenantId, eventId: eventInsert.data.id,
    addonId: request500.payload.addon.addon_id,
  });
  check(activate500.status === 200, "equipe ativa adicional personalizado de 500 convidados");
  const after500 = await invoke("client-portal-guests", client.accessToken, {
    action: "list", eventId: eventInsert.data.id,
  });
  check(after500.status === 200 && after500.payload.entitlement.total_limit === 800,
    "capacidade cresce de 300 para 800 após ativar +500, sem limite fixo de 300");
  const guest801 = await invoke("client-portal-guests", client.accessToken, {
    action: "create", eventId: eventInsert.data.id, fullName: "Convidado 801 HTTP",
  });
  check(guest801.status === 201, "cadastro além do antigo teto de 300 é liberado após aprovação");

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
  const eventsAfterRevoke = await invoke("client-portal-event", client.accessToken, {});
  check(eventsAfterRevoke.status === 200 && eventsAfterRevoke.payload.events.length === 0,
    "revogação remove imediatamente o evento da lista autorizada");

  const third = await invoke("create-client-portal-invite", staff.accessToken, request);
  check(third.status === 201, "equipe consegue emitir novo convite após revogação");
  const thirdToken = new URL(third.payload.inviteUrl).searchParams.get("token") ?? "";
  const reactivated = await invoke("accept-client-portal-invite", client.accessToken, { token: thirdToken });
  check(reactivated.status === 200, "novo aceite reativa a associação sem duplicá-la");
  const eventsAfterReactivate = await invoke("client-portal-event", client.accessToken, {});
  check(eventsAfterReactivate.status === 200 && eventsAfterReactivate.payload.events.length === 1,
    "novo aceite restaura somente o evento vinculado");

  const unauthorized = await invoke("create-client-portal-invite", client.accessToken, request);
  check(unauthorized.status === 403, "contratante não pode gerar convites administrativos");

  const wrongEmail = await invoke("accept-client-portal-invite", other.accessToken, { token: thirdToken });
  check(wrongEmail.status === 400, "usuário com e-mail diferente não aceita o convite");

  const blockedOrigin = await invoke("create-client-portal-invite", staff.accessToken, request, "https://attacker.invalid");
  check(blockedOrigin.status === 403, "origem não autorizada é bloqueada");

  console.log(`Resultado Portal HTTP E2E: ${assertions}/${assertions} verificações aprovadas.`);
} finally {
  if (tenantBId) await admin.from("tenants").delete().eq("id", tenantBId);
  if (tenantId) await admin.from("tenants").delete().eq("id", tenantId);
  if (staffId) await admin.auth.admin.deleteUser(staffId);
  if (clientId) await admin.auth.admin.deleteUser(clientId);
  if (otherId) await admin.auth.admin.deleteUser(otherId);
  if (otherStaffId) await admin.auth.admin.deleteUser(otherStaffId);
}
