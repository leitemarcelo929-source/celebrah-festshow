import { authenticate, options, originAllowed, readJson, response, uuid } from "../_shared/portal.ts";

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return originAllowed(req) ? options(req) : new Response(null, { status: 403 });
  if (req.method !== "POST") return response(req, 405, { error: "method_not_allowed" });
  if (!originAllowed(req)) return response(req, 403, { error: "origin_not_allowed" });

  try {
    const auth = await authenticate(req);
    if (!auth) return response(req, 401, { error: "authentication_required" });
    const body = await readJson(req);
    if (!body || (body.eventId !== undefined && body.eventId !== null && !uuid(body.eventId))) {
      return response(req, 400, { error: "invalid_request" });
    }

    const { data, error } = await auth.admin.rpc("portal_list_client_events", {
      p_user_id: auth.user.id,
      p_event_id: body.eventId ?? null,
    });
    if (error || !Array.isArray(data)) {
      return response(req, 403, { error: "event_access_unavailable" });
    }
    if (body.eventId && data.length === 0) {
      return response(req, 404, { error: "event_not_available" });
    }
    return response(req, 200, { events: data });
  } catch {
    return response(req, 500, { error: "internal_error" });
  }
});
