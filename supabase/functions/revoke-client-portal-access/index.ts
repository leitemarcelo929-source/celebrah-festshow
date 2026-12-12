import { authenticate, options, originAllowed, readJson, response, uuid } from "../_shared/portal.ts";

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return originAllowed(req) ? options(req) : new Response(null, { status: 403 });
  if (req.method !== "POST") return response(req, 405, { error: "method_not_allowed" });
  if (!originAllowed(req)) return response(req, 403, { error: "origin_not_allowed" });

  try {
    const auth = await authenticate(req);
    if (!auth) return response(req, 401, { error: "authentication_required" });
    const body = await readJson(req);
    if (!body || !uuid(body.tenantId) || !uuid(body.eventId) || !uuid(body.inviteId)) {
      return response(req, 400, { error: "invalid_request" });
    }

    const { data, error } = await auth.admin.rpc("portal_revoke_client_access", {
      p_actor_user_id: auth.user.id,
      p_tenant_id: body.tenantId,
      p_event_id: body.eventId,
      p_invite_id: body.inviteId,
    });
    if (error || !Array.isArray(data) || !data[0]) {
      return response(req, 403, { error: "access_could_not_be_revoked" });
    }
    const row = data[0] as { invite_revoked: boolean; access_revoked: boolean };
    return response(req, 200, { revoked: row.invite_revoked || row.access_revoked });
  } catch {
    return response(req, 500, { error: "internal_error" });
  }
});
