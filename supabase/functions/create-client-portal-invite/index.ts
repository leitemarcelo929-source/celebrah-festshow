import { authenticate, options, originAllowed, readJson, response, text, uuid, validEmail } from "../_shared/portal.ts";

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return originAllowed(req) ? options(req) : new Response(null, { status: 403 });
  if (req.method !== "POST") return response(req, 405, { error: "method_not_allowed" });
  if (!originAllowed(req)) return response(req, 403, { error: "origin_not_allowed" });

  try {
    const auth = await authenticate(req);
    if (!auth) return response(req, 401, { error: "authentication_required" });
    const body = await readJson(req);
    if (!body || !uuid(body.tenantId) || !uuid(body.clientId) || !uuid(body.eventId) || !validEmail(body.email)) {
      return response(req, 400, { error: "invalid_request" });
    }
    const days = body.expiresInDays === undefined ? 7 : Number(body.expiresInDays);
    if (!Number.isInteger(days) || days < 1 || days > 30) {
      return response(req, 400, { error: "invalid_expiry" });
    }
    const baseUrl = Deno.env.get("CLIENT_PORTAL_BASE_URL")?.trim();
    if (!baseUrl || !/^https:\/\//i.test(baseUrl)) {
      return response(req, 503, { error: "portal_url_not_configured" });
    }

    const randomBytes = new Uint8Array(32);
    crypto.getRandomValues(randomBytes);
    const rawToken = Array.from(randomBytes, (byte) => byte.toString(16).padStart(2, "0")).join("");

    const { data, error } = await auth.admin.rpc("portal_create_client_invite", {
      p_actor_user_id: auth.user.id,
      p_tenant_id: body.tenantId,
      p_client_id: body.clientId,
      p_event_id: body.eventId,
      p_email: body.email.trim(),
      p_raw_token: rawToken,
      p_expires_in: `${days} days`,
    });
    if (error?.message?.includes("invite_rate_limited")) {
      return response(req, 429, { error: "invite_rate_limited" });
    }
    if (error || !Array.isArray(data) || !data[0]?.invite_id || !data[0]?.raw_token) {
      return response(req, 403, { error: "invite_could_not_be_created" });
    }

    const row = data[0] as { invite_id: string; raw_token: string; expires_at: string };
    const link = new URL("/client/accept", baseUrl);
    link.searchParams.set("token", row.raw_token);
    return response(req, 201, {
      inviteId: row.invite_id,
      inviteUrl: link.toString(),
      expiresAt: row.expires_at,
    });
  } catch {
    return response(req, 500, { error: "internal_error" });
  }
});
