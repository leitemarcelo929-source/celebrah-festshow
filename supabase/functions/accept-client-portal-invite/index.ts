import { authenticate, options, originAllowed, readJson, response, text } from "../_shared/portal.ts";

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return originAllowed(req) ? options(req) : new Response(null, { status: 403 });
  if (req.method !== "POST") return response(req, 405, { error: "method_not_allowed" });
  if (!originAllowed(req)) return response(req, 403, { error: "origin_not_allowed" });

  try {
    const auth = await authenticate(req);
    if (!auth) return response(req, 401, { error: "authentication_required" });
    const body = await readJson(req);
    if (!body || !text(body.token, 64) || body.token.length !== 64 || !/^[0-9a-f]{64}$/.test(body.token)) {
      return response(req, 400, { error: "invalid_request" });
    }

    const { data, error } = await auth.admin.rpc("portal_accept_client_invite", {
      p_user_id: auth.user.id,
      p_raw_token: body.token,
    });
    if (error || !Array.isArray(data) || !data[0]?.access_id) {
      return response(req, 400, { error: "invite_invalid_or_unavailable" });
    }
    const row = data[0] as { access_id: string; event_id: string; already_accepted: boolean };
    return response(req, 200, {
      accepted: true,
      accessId: row.access_id,
      eventId: row.event_id,
      alreadyAccepted: row.already_accepted,
    });
  } catch {
    return response(req, 500, { error: "internal_error" });
  }
});
