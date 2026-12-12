import { authenticate, options, originAllowed, readJson, response, text, uuid, validEmail } from "../_shared/portal.ts";

function optionalText(value: unknown, max: number): boolean {
  return value === undefined || value === null || value === "" ||
    (typeof value === "string" && value.length <= max);
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return originAllowed(req) ? options(req) : new Response(null, { status: 403 });
  if (req.method !== "POST") return response(req, 405, { error: "method_not_allowed" });
  if (!originAllowed(req)) return response(req, 403, { error: "origin_not_allowed" });

  try {
    const auth = await authenticate(req);
    if (!auth) return response(req, 401, { error: "authentication_required" });
    const body = await readJson(req);
    if (!body || !uuid(body.eventId) || !text(body.action, 24)) {
      return response(req, 400, { error: "invalid_request" });
    }

    if (body.action === "list") {
      const { data: allowedEvents, error: accessError } = await auth.admin.rpc("portal_list_client_events", {
        p_user_id: auth.user.id,
        p_event_id: body.eventId,
      });
      if (accessError || !Array.isArray(allowedEvents) || allowedEvents.length === 0) {
        return response(req, 404, { error: "event_not_available" });
      }
      const [{ data: guests, error: guestsError }, { data: entitlement, error: entitlementError }] = await Promise.all([
        auth.admin.rpc("portal_list_client_guests", {
          p_user_id: auth.user.id,
          p_event_id: body.eventId,
        }),
        auth.admin.rpc("portal_get_client_guest_entitlement", {
          p_user_id: auth.user.id,
          p_event_id: body.eventId,
        }),
      ]);
      if (guestsError || !Array.isArray(guests)) return response(req, 404, { error: "event_not_available" });
      if (entitlementError || !Array.isArray(entitlement) || !entitlement[0]) {
        return response(req, 409, { error: "guest_entitlement_not_configured" });
      }
      return response(req, 200, { guests, entitlement: entitlement[0] });
    }

    if (body.action === "create" || body.action === "update") {
      if (!text(body.fullName, 160) || !optionalText(body.phone, 40) ||
          !optionalText(body.email, 254) ||
          (typeof body.email === "string" && body.email.trim() !== "" && !validEmail(body.email))) {
        return response(req, 400, { error: "invalid_guest_data" });
      }
      const common = {
        p_user_id: auth.user.id,
        p_event_id: body.eventId,
        p_full_name: body.fullName.trim(),
        p_phone: typeof body.phone === "string" ? body.phone.trim() : null,
        p_email: typeof body.email === "string" ? body.email.trim() : null,
      };
      if (body.action === "create") {
        const { data, error } = await auth.admin.rpc("portal_create_client_guest", common);
        if (error?.message?.includes("guest_limit_reached")) {
          return response(req, 409, { error: "guest_limit_reached" });
        }
        if (error?.message?.includes("guest_entitlement_not_configured")) {
          return response(req, 409, { error: "guest_entitlement_not_configured" });
        }
        if (error || !Array.isArray(data) || !data[0]) return response(req, 404, { error: "guest_could_not_be_saved" });
        return response(req, 201, { guest: data[0] });
      }
      if (!uuid(body.guestId)) return response(req, 400, { error: "invalid_guest_data" });
      const { data, error } = await auth.admin.rpc("portal_update_client_guest", {
        ...common, p_guest_id: body.guestId,
      });
      if (error || !Array.isArray(data) || !data[0]) return response(req, 404, { error: "guest_could_not_be_saved" });
      return response(req, 200, { guest: data[0] });
    }

    if (body.action === "mark_invitation_sent") {
      if (!uuid(body.guestId)) return response(req, 400, { error: "invalid_guest_data" });
      const { data, error } = await auth.admin.rpc("portal_mark_client_guest_invitation_sent", {
        p_user_id: auth.user.id,
        p_event_id: body.eventId,
        p_guest_id: body.guestId,
      });
      if (error || typeof data !== "string") {
        return response(req, 404, { error: "guest_not_available" });
      }
      return response(req, 200, { invitation_sent_at: data });
    }

    if (body.action === "request_addon") {
      if (typeof body.blockSize !== "number" || !Number.isInteger(body.blockSize) ||
          body.blockSize < 20 || (![20, 50, 100].includes(body.blockSize) && body.blockSize <= 100)) {
        return response(req, 400, { error: "invalid_guest_addon_size" });
      }
      const { data, error } = await auth.admin.rpc("portal_request_client_guest_addon", {
        p_user_id: auth.user.id,
        p_event_id: body.eventId,
        p_block_size: body.blockSize,
      });
      if (error?.message?.includes("guest_addon_price_not_configured")) {
        return response(req, 409, { error: "guest_addon_price_not_configured" });
      }
      if (error?.message?.includes("guest_limit_not_reached")) {
        return response(req, 409, { error: "guest_limit_not_reached" });
      }
      if (error || !Array.isArray(data) || !data[0]) {
        return response(req, 404, { error: "guest_addon_request_failed" });
      }
      return response(req, 201, { addon: data[0] });
    }

    if (body.action === "delete") {
      if (!uuid(body.guestId)) return response(req, 400, { error: "invalid_guest_data" });
      const { data, error } = await auth.admin.rpc("portal_delete_client_guest", {
        p_user_id: auth.user.id,
        p_event_id: body.eventId,
        p_guest_id: body.guestId,
      });
      if (error || data !== true) return response(req, 404, { error: "guest_not_available" });
      return response(req, 200, { deleted: true });
    }

    return response(req, 400, { error: "unsupported_action" });
  } catch {
    return response(req, 500, { error: "internal_error" });
  }
});
