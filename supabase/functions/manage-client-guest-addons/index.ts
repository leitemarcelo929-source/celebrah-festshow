import { authenticate, options, originAllowed, readJson, response, uuid } from "../_shared/portal.ts";

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return originAllowed(req) ? options(req) : new Response(null, { status: 403 });
  if (req.method !== "POST") return response(req, 405, { error: "method_not_allowed" });
  if (!originAllowed(req)) return response(req, 403, { error: "origin_not_allowed" });

  try {
    const auth = await authenticate(req);
    if (!auth) return response(req, 401, { error: "authentication_required" });
    const body = await readJson(req);
    if (!body || !["list", "activate"].includes(String(body.action))) {
      return response(req, 400, { error: "invalid_request" });
    }

    if (body.action === "list") {
      const { data, error } = await auth.admin.rpc("portal_list_pending_client_guest_addons", {
        p_actor_user_id: auth.user.id,
      });
      if (error?.message?.includes("not_authorized")) {
        return response(req, 403, { error: "not_authorized" });
      }
      if (error || !Array.isArray(data)) {
        return response(req, 500, { error: "pending_addons_unavailable" });
      }
      return response(req, 200, { authorized: true, requests: data });
    }

    if (!uuid(body.tenantId) || !uuid(body.eventId) || !uuid(body.addonId)) {
      return response(req, 400, { error: "invalid_request" });
    }
    const { data, error } = await auth.admin.rpc("portal_activate_client_guest_addon", {
      p_actor_user_id: auth.user.id,
      p_tenant_id: body.tenantId,
      p_event_id: body.eventId,
      p_addon_id: body.addonId,
    });
    if (error?.message?.includes("not_authorized")) {
      return response(req, 403, { error: "not_authorized" });
    }
    if (error || data !== true) {
      return response(req, 409, { error: "addon_activation_failed" });
    }
    return response(req, 200, { activated: true });
  } catch {
    return response(req, 500, { error: "internal_error" });
  }
});
