import { corsHeaders, errorResponse, jsonResponse } from "../_shared/cors.ts";
import { normalizeWaylStatus } from "../_shared/crypto.ts";
import { authenticateRequest } from "../_shared/supabase.ts";
import { fetchWaylPaymentLink } from "../_shared/wayl.ts";

interface VerifyPaymentRequest {
  referenceId: string;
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
      return errorResponse("UNAUTHENTICATED", "Valid session required", 401);
    }

    const { data: verifiedSession } = await auth.adminClient
      .from("verified_device_sessions")
      .select("id, pharmacy_devices!inner(status)")
      .eq("user_id", auth.userId)
      .eq("auth_session_id", auth.sessionId)
      .is("revoked_at", null)
      .eq("pharmacy_devices.status", "active")
      .maybeSingle();

    if (!verifiedSession) {
      return errorResponse("DEVICE_NOT_VERIFIED", "Device verification required", 403);
    }

    const body = (await req.json()) as VerifyPaymentRequest;
    const referenceId = (body.referenceId ?? "").trim();
    if (!referenceId) {
      return errorResponse("INVALID_INPUT", "referenceId is required", 400);
    }

    const { data: payment, error: paymentErr } = await auth.adminClient
      .from("payments")
      .select("*")
      .eq("reference_id", referenceId)
      .maybeSingle();

    if (paymentErr || !payment) {
      return errorResponse("PAYMENT_NOT_FOUND", "Payment not found", 404);
    }

    const { data: membership } = await auth.adminClient
      .from("pharmacy_members")
      .select("role")
      .eq("pharmacy_id", payment.pharmacy_id)
      .eq("user_id", auth.userId)
      .eq("is_active", true)
      .maybeSingle();

    if (!membership) {
      return errorResponse("FORBIDDEN", "Access denied to this payment", 403);
    }

    if (payment.status === "paid") {
      const { data: sub } = await auth.adminClient
        .from("subscriptions")
        .select("*")
        .eq("payment_id", payment.id)
        .maybeSingle();

      return jsonResponse({
        payment,
        subscription: sub,
        verifiedWithWayl: true,
      });
    }

    const waylApiKey = (Deno.env.get("WAYL_API_KEY") ?? "").trim();
    if (!waylApiKey) {
      return jsonResponse({
        payment,
        subscription: null,
        verifiedWithWayl: false,
      });
    }

    const waylData = await fetchWaylPaymentLink(waylApiKey, referenceId);
    const normalized = normalizeWaylStatus(
      waylData.status ?? null,
      waylData.paymentStatus ?? null,
    );

    const waylTotal = typeof waylData.total === "number"
      ? waylData.total
      : Number(payment.amount);
    const waylCurrency = waylData.currency ?? payment.currency;

    if (
      Math.round(waylTotal) !== Math.round(Number(payment.amount)) ||
      waylCurrency !== payment.currency
    ) {
      return errorResponse(
        "PAYMENT_INTEGRITY_MISMATCH",
        "Payment amount or currency mismatch detected",
        400,
      );
    }

    if (normalized === "paid") {
      const { data: activation, error: actErr } = await auth.adminClient.rpc(
        "activate_subscription_from_payment",
        {
          p_reference_id: referenceId,
          p_wayl_transaction_id: waylData.id ?? waylData.code ?? "",
          p_wayl_raw_status:
            waylData.paymentStatus ?? waylData.status ?? "Complete",
          p_amount: waylTotal,
          p_currency: waylCurrency,
          p_paid_at: new Date().toISOString(),
        },
      );

      if (actErr) {
        return errorResponse("ACTIVATION_FAILED", actErr.message, 500);
      }

      const { data: updatedPayment } = await auth.adminClient
        .from("payments")
        .select("*")
        .eq("id", payment.id)
        .single();

      return jsonResponse({
        payment: updatedPayment,
        activation,
        verifiedWithWayl: true,
      });
    }

    const { data: refreshed } = await auth.adminClient
      .from("payments")
      .update({
        status: normalized,
        wayl_raw_status: waylData.paymentStatus ?? waylData.status ?? null,
        wayl_transaction_id:
          waylData.id ?? waylData.code ?? payment.wayl_transaction_id,
      })
      .eq("id", payment.id)
      .neq("status", "paid")
      .select("*")
      .maybeSingle();

    return jsonResponse({
      payment: refreshed ?? payment,
      subscription: null,
      verifiedWithWayl: true,
    });
  } catch (err) {
    const message = err instanceof Error ? err.message : "Unexpected error";
    return errorResponse("INTERNAL_ERROR", message, 500);
  }
});
