import { corsHeaders, errorResponse, jsonResponse } from "../_shared/cors.ts";
import { authenticateRequest } from "../_shared/supabase.ts";
import { createWaylPaymentLink } from "../_shared/wayl.ts";

interface CreateWaylPaymentRequest {
  pharmacyId: string;
  planId: string;
  redirectionUrl?: string;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return errorResponse("METHOD_NOT_ALLOWED", "Only POST is supported", 405);
  }

  try {
    const auth = await authenticateRequest(req);
    if (!auth || !auth.sessionId) {
      return errorResponse("UNAUTHENTICATED", "Valid authenticated session required", 401);
    }

    // Server-side verification of active device session
    const { data: verifiedSession } = await auth.adminClient
      .from("verified_device_sessions")
      .select("id, pharmacy_devices!inner(status)")
      .eq("user_id", auth.userId)
      .eq("auth_session_id", auth.sessionId)
      .is("revoked_at", null)
      .eq("pharmacy_devices.status", "active")
      .maybeSingle();

    if (!verifiedSession) {
      return errorResponse(
        "DEVICE_NOT_VERIFIED",
        "Active bound device verification required",
        403,
      );
    }

    const body = (await req.json()) as CreateWaylPaymentRequest;
    const pharmacyId = (body.pharmacyId ?? "").trim();
    const planId = (body.planId ?? "").trim();

    if (!pharmacyId || !planId) {
      return errorResponse(
        "INVALID_INPUT",
        "pharmacyId and planId are required",
        400,
      );
    }

    // Verify user belongs to pharmacy
    const { data: membership } = await auth.adminClient
      .from("pharmacy_members")
      .select("role")
      .eq("pharmacy_id", pharmacyId)
      .eq("user_id", auth.userId)
      .eq("is_active", true)
      .maybeSingle();

    if (!membership) {
      return errorResponse(
        "FORBIDDEN_PHARMACY_ACCESS",
        "User does not belong to this pharmacy",
        403,
      );
    }

    // Retrieve plan price and duration strictly from database (never trust client)
    const { data: plan, error: planErr } = await auth.adminClient
      .from("subscription_plans")
      .select("*")
      .eq("id", planId)
      .eq("is_active", true)
      .single();

    if (planErr || !plan) {
      return errorResponse(
        "PLAN_NOT_FOUND",
        "Active subscription plan not found",
        404,
      );
    }

    const waylApiKey = (Deno.env.get("WAYL_API_KEY") ?? "").trim();
    const waylWebhookSecret = (Deno.env.get("WAYL_WEBHOOK_SECRET") ?? "").trim();
    const rawEnv = (Deno.env.get("WAYL_ENV") ?? "test").trim().toLowerCase();
    const waylEnv: "test" | "live" = rawEnv === "live" ? "live" : "test";
    const supabaseUrl = (Deno.env.get("SUPABASE_URL") ?? "").replace(/\/$/, "");

    if (!waylApiKey || waylWebhookSecret.length < 10 || !supabaseUrl) {
      return errorResponse(
        "PAYMENT_GATEWAY_NOT_CONFIGURED",
        "Wayl payment gateway secrets (WAYL_API_KEY, WAYL_WEBHOOK_SECRET) are not configured on the server.",
        503,
      );
    }

    const amount = Number(plan.price_iqd);
    if (!Number.isFinite(amount) || amount <= 0) {
      return errorResponse("INVALID_PLAN_PRICE", "Invalid plan price configuration", 500);
    }

    const shortPharmacy = pharmacyId.replace(/-/g, "").slice(0, 8);
    const randomPart = crypto.randomUUID().replace(/-/g, "").slice(0, 8);
    const referenceId = `PHX-${shortPharmacy}-${Date.now()}-${randomPart}`;

    const { data: paymentRow, error: insertErr } = await auth.adminClient
      .from("payments")
      .insert({
        pharmacy_id: pharmacyId,
        user_id: auth.userId,
        subscription_plan_id: plan.id,
        reference_id: referenceId,
        amount,
        currency: plan.currency,
        status: "pending",
        wayl_env: waylEnv,
        metadata: {
          plan_code: plan.code,
          duration_days: plan.duration_days,
        },
      })
      .select("*")
      .single();

    if (insertErr || !paymentRow) {
      return errorResponse(
        "PAYMENT_CREATION_FAILED",
        insertErr?.message ?? "Could not create payment record",
        500,
      );
    }

    const webhookUrl = `${supabaseUrl}/functions/v1/wayl-webhook`;
    const redirectionUrl =
      (body.redirectionUrl ?? "").trim() ||
      `https://pharmex.app/payment-return?referenceId=${encodeURIComponent(referenceId)}`;

    try {
      const linkData = await createWaylPaymentLink({
        apiKey: waylApiKey,
        env: waylEnv,
        referenceId,
        totalIqd: amount,
        label: `PHARMEX - ${plan.name_en} (${plan.duration_days} days)`,
        webhookUrl,
        webhookSecret: waylWebhookSecret,
        redirectionUrl,
        customParameter: pharmacyId,
      });

      const { data: updatedPayment } = await auth.adminClient
        .from("payments")
        .update({
          payment_url: linkData.url ?? null,
          wayl_transaction_id: linkData.id ?? linkData.code ?? null,
          wayl_raw_status: linkData.status ?? "Created",
        })
        .eq("id", paymentRow.id)
        .select("*")
        .single();

      await auth.adminClient.from("security_audit_logs").insert({
        pharmacy_id: pharmacyId,
        user_id: auth.userId,
        action: "payment_link_created",
        entity_type: "payment",
        entity_id: paymentRow.id,
        details: {
          reference_id: referenceId,
          plan_code: plan.code,
          amount,
          currency: plan.currency,
          wayl_env: waylEnv,
        },
      });

      return jsonResponse({
        paymentId: paymentRow.id,
        referenceId,
        paymentUrl: updatedPayment?.payment_url ?? linkData.url,
        waylTransactionId: updatedPayment?.wayl_transaction_id ?? null,
        amount,
        currency: plan.currency,
        status: "pending",
        env: waylEnv,
      });
    } catch (waylError) {
      const errMessage = waylError instanceof Error
        ? waylError.message
        : "Wayl payment link creation failed";

      await auth.adminClient
        .from("payments")
        .update({
          status: "failed",
          wayl_raw_status: "link_creation_error",
          metadata: {
            ...(paymentRow.metadata as Record<string, unknown>),
            error: errMessage,
          },
        })
        .eq("id", paymentRow.id);

      return errorResponse("WAYL_API_ERROR", errMessage, 502, {
        paymentId: paymentRow.id,
        referenceId,
      });
    }
  } catch (err) {
    const message = err instanceof Error ? err.message : "Unexpected error";
    return errorResponse("INTERNAL_ERROR", message, 500);
  }
});
