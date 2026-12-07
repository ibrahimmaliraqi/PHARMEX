import { corsHeaders, errorResponse, jsonResponse } from "../_shared/cors.ts";
import {
  normalizeWaylStatus,
  sha256Hex,
  verifyWaylWebhookSignature,
} from "../_shared/crypto.ts";
import { createAdminClient } from "../_shared/supabase.ts";
import { extractWaylPayloadFields, fetchWaylPaymentLink } from "../_shared/wayl.ts";

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return errorResponse("METHOD_NOT_ALLOWED", "Only POST is supported", 405);
  }

  const adminClient = createAdminClient();
  const webhookSecret = (Deno.env.get("WAYL_WEBHOOK_SECRET") ?? "").trim();
  if (!webhookSecret) {
    return errorResponse(
      "WEBHOOK_SECRET_NOT_CONFIGURED",
      "WAYL_WEBHOOK_SECRET is not set",
      503,
    );
  }

  // CRITICAL: Read exact raw request body bytes BEFORE any JSON parsing
  const rawBytes = new Uint8Array(await req.arrayBuffer());
  const signatureHeader = req.headers.get("x-wayl-signature-256");

  const signatureValid = await verifyWaylWebhookSignature(
    rawBytes,
    signatureHeader,
    webhookSecret,
  );

  const rawText = new TextDecoder().decode(rawBytes);
  let parsedPayload: Record<string, unknown> = {};
  try {
    parsedPayload = JSON.parse(rawText) as Record<string, unknown>;
  } catch {
    if (!signatureValid) {
      return errorResponse("INVALID_SIGNATURE", "Invalid webhook signature", 401);
    }
    return errorResponse("INVALID_JSON", "Malformed JSON webhook body", 400);
  }

  const extracted = extractWaylPayloadFields(parsedPayload);
  const referenceId = extracted.referenceId ?? "unknown";
  const bodyHash = await sha256Hex(rawBytes);
  const eventKey = `${referenceId}:${signatureValid ? "valid" : "invalid"}:${bodyHash}`;

  if (!signatureValid) {
    await adminClient
      .from("payment_webhook_events")
      .upsert(
        {
          reference_id: referenceId,
          event_key: eventKey,
          wayl_status: extracted.status,
          wayl_payment_status: extracted.paymentStatus,
          signature_valid: false,
          payload: parsedPayload,
          processed: true,
          processing_error: "Invalid x-wayl-signature-256 header",
          processed_at: new Date().toISOString(),
        },
        { onConflict: "event_key", ignoreDuplicates: true },
      );

    return errorResponse("INVALID_SIGNATURE", "Invalid webhook signature", 401);
  }

  if (!extracted.referenceId) {
    return errorResponse("MISSING_REFERENCE_ID", "referenceId missing from payload", 400);
  }

  // Idempotency guard: reject/acknowledge duplicate already-processed identical webhooks
  const { data: existingEvent } = await adminClient
    .from("payment_webhook_events")
    .select("id, processed")
    .eq("event_key", eventKey)
    .maybeSingle();

  if (existingEvent?.processed) {
    return jsonResponse({ received: true, duplicate: true });
  }

  await adminClient
    .from("payment_webhook_events")
    .upsert(
      {
        reference_id: extracted.referenceId,
        event_key: eventKey,
        wayl_status: extracted.status,
        wayl_payment_status: extracted.paymentStatus,
        signature_valid: true,
        payload: parsedPayload,
        processed: false,
      },
      { onConflict: "event_key", ignoreDuplicates: true },
    );

  try {
    const { data: payment, error: paymentErr } = await adminClient
      .from("payments")
      .select("*")
      .eq("reference_id", extracted.referenceId)
      .maybeSingle();

    if (paymentErr || !payment) {
      throw new Error(`Unknown referenceId: ${extracted.referenceId}`);
    }

    // Cross-verify against Wayl API if WAYL_API_KEY is available
    let authoritativeStatus = extracted.status;
    let authoritativePaymentStatus = extracted.paymentStatus;
    let authoritativeTotal = extracted.total;
    let authoritativeCurrency = extracted.currency;
    let authoritativeTxId = extracted.transactionId;

    const waylApiKey = (Deno.env.get("WAYL_API_KEY") ?? "").trim();
    if (waylApiKey) {
      const liveLink = await fetchWaylPaymentLink(
        waylApiKey,
        extracted.referenceId,
      );
      authoritativeStatus = liveLink.status ?? authoritativeStatus;
      authoritativePaymentStatus =
        liveLink.paymentStatus ?? authoritativePaymentStatus;
      authoritativeTotal =
        typeof liveLink.total === "number" ? liveLink.total : authoritativeTotal;
      authoritativeCurrency = liveLink.currency ?? authoritativeCurrency;
      authoritativeTxId =
        liveLink.id ?? liveLink.code ?? authoritativeTxId;
    }

    if (
      authoritativeCurrency !== null &&
      authoritativeCurrency !== payment.currency
    ) {
      throw new Error(
        `Currency mismatch: expected ${payment.currency}, got ${authoritativeCurrency}`,
      );
    }

    if (
      authoritativeTotal !== null &&
      Math.round(authoritativeTotal) !== Math.round(Number(payment.amount))
    ) {
      throw new Error(
        `Amount mismatch: expected ${payment.amount}, got ${authoritativeTotal}`,
      );
    }

    const normalized = normalizeWaylStatus(
      authoritativeStatus,
      authoritativePaymentStatus,
    );

    if (normalized === "paid") {
      const { error: actErr } = await adminClient.rpc(
        "activate_subscription_from_payment",
        {
          p_reference_id: extracted.referenceId,
          p_wayl_transaction_id: authoritativeTxId ?? "",
          p_wayl_raw_status:
            authoritativePaymentStatus ?? authoritativeStatus ?? "Complete",
          p_amount: Number(payment.amount),
          p_currency: payment.currency,
          p_paid_at: new Date().toISOString(),
        },
      );
      if (actErr) {
        throw new Error(actErr.message);
      }
    } else if (payment.status !== "paid") {
      await adminClient
        .from("payments")
        .update({
          status: normalized,
          wayl_raw_status:
            authoritativePaymentStatus ?? authoritativeStatus ?? null,
          wayl_transaction_id:
            authoritativeTxId ?? payment.wayl_transaction_id,
        })
        .eq("id", payment.id)
        .neq("status", "paid");
    }

    await adminClient
      .from("payment_webhook_events")
      .update({
        processed: true,
        processing_error: null,
        processed_at: new Date().toISOString(),
      })
      .eq("event_key", eventKey);

    return jsonResponse({
      received: true,
      referenceId: extracted.referenceId,
      status: normalized,
    });
  } catch (err) {
    const message = err instanceof Error ? err.message : "Processing failed";
    await adminClient
      .from("payment_webhook_events")
      .update({
        processed: true,
        processing_error: message,
        processed_at: new Date().toISOString(),
      })
      .eq("event_key", eventKey);

    return errorResponse("WEBHOOK_PROCESSING_ERROR", message, 400);
  }
});
