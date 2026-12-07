import { corsHeaders, errorResponse, jsonResponse } from "../_shared/cors.ts";
import { constantTimeEqualStrings } from "../_shared/crypto.ts";
import { authenticateRequest, createAdminClient } from "../_shared/supabase.ts";

interface AdminResetPayload {
  action: "list_requests" | "unlink_user_device" | "reject_recovery";
  targetUserId?: string;
  recoveryRequestId?: string;
  reason?: string;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return errorResponse("METHOD_NOT_ALLOWED", "Only POST is supported", 405);
  }

  try {
    const adminSecret = Deno.env.get("ADMIN_API_SECRET") ?? "";
    const providedSecret = req.headers.get("x-admin-secret") ?? "";
    const hasValidSecret =
      adminSecret.length >= 16 &&
      providedSecret.length > 0 &&
      constantTimeEqualStrings(adminSecret, providedSecret);

    let reviewerUserId: string | null = null;
    const adminClient = createAdminClient();

    if (!hasValidSecret) {
      const auth = await authenticateRequest(req);
      if (!auth) {
        return errorResponse("UNAUTHENTICATED", "Admin authentication required", 401);
      }
      const { data: profile } = await adminClient
        .from("profiles")
        .select("is_platform_admin")
        .eq("id", auth.userId)
        .maybeSingle();

      if (!profile?.is_platform_admin) {
        return errorResponse("FORBIDDEN", "Platform admin privileges required", 403);
      }
      reviewerUserId = auth.userId;
    }

    const body = (await req.json()) as AdminResetPayload;

    if (body.action === "list_requests") {
      const { data, error } = await adminClient
        .from("device_recovery_requests")
        .select(
          "id, user_id, pharmacy_id, requested_device_id, requested_device_name, requested_platform, reason, status, created_at, profiles!device_recovery_requests_user_id_fkey(full_name, email)",
        )
        .eq("status", "pending")
        .order("created_at", { ascending: true });

      if (error) {
        return errorResponse("QUERY_FAILED", error.message, 400);
      }
      return jsonResponse({ requests: data ?? [] });
    }

    if (body.action === "unlink_user_device") {
      if (!body.targetUserId) {
        return errorResponse("INVALID_INPUT", "targetUserId is required", 400);
      }
      const { data, error } = await adminClient.rpc("admin_unlink_user_device", {
        p_target_user_id: body.targetUserId,
        p_reason: (body.reason ?? "").trim() || "Administrative device reset",
        p_recovery_request_id: body.recoveryRequestId ?? null,
        p_reviewer_user_id: reviewerUserId,
      });

      if (error) {
        return errorResponse("UNLINK_FAILED", error.message, 400);
      }
      return jsonResponse({ result: data });
    }

    if (body.action === "reject_recovery") {
      if (!body.recoveryRequestId) {
        return errorResponse(
          "INVALID_INPUT",
          "recoveryRequestId is required",
          400,
        );
      }
      const { data, error } = await adminClient
        .from("device_recovery_requests")
        .update({
          status: "rejected",
          admin_notes: (body.reason ?? "").trim() || "Rejected by administrator",
          reviewed_by: reviewerUserId,
          reviewed_at: new Date().toISOString(),
        })
        .eq("id", body.recoveryRequestId)
        .select("id, status, reviewed_at")
        .single();

      if (error) {
        return errorResponse("REJECT_FAILED", error.message, 400);
      }
      return jsonResponse({ request: data });
    }

    return errorResponse("UNKNOWN_ACTION", "Unsupported admin action", 400);
  } catch (err) {
    const message = err instanceof Error ? err.message : "Unexpected error";
    return errorResponse("INTERNAL_ERROR", message, 500);
  }
});
