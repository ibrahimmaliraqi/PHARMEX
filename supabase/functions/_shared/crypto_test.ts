import {
  bytesToBase64,
  computeHmacSha256Hex,
  constantTimeEqualStrings,
  normalizeWaylStatus,
  verifyEd25519Signature,
  verifyWaylWebhookSignature,
} from "./crypto.ts";
import { extractWaylPayloadFields } from "./wayl.ts";

function assert(condition: boolean, message: string): void {
  if (!condition) {
    throw new Error(`Assertion failed: ${message}`);
  }
}

Deno.test("Wayl webhook HMAC-SHA256 verification accepts exact raw body and rejects tampered body or signature", async () => {
  const secret = "super_secret_wayl_key_12345";
  const rawBody = '{"referenceId":"PHX-123","status":"Complete","paymentStatus":"Paid","total":15000,"currency":"IQD"}';
  const rawBytes = new TextEncoder().encode(rawBody);
  const validSig = await computeHmacSha256Hex(secret, rawBytes);

  assert(
    await verifyWaylWebhookSignature(rawBytes, validSig, secret),
    "Expected valid signature to succeed",
  );
  assert(
    !(await verifyWaylWebhookSignature(rawBytes, "0".repeat(64), secret)),
    "Expected forged signature to fail",
  );
  assert(
    !(await verifyWaylWebhookSignature(rawBytes, null, secret)),
    "Expected missing signature to fail",
  );

  // Re-serialized JSON with whitespace change must fail HMAC check
  const reserialized = JSON.stringify(JSON.parse(rawBody), null, 2);
  const alteredBytes = new TextEncoder().encode(reserialized);
  assert(
    !(await verifyWaylWebhookSignature(alteredBytes, validSig, secret)),
    "Expected whitespace-altered body to fail raw signature verification",
  );
});

Deno.test("Ed25519 device proof verification validates authentic device keypair and rejects forged key", async () => {
  const keyPair = (await crypto.subtle.generateKey("Ed25519", true, [
    "sign",
    "verify",
  ])) as CryptoKeyPair;
  const rawPub = new Uint8Array(
    await crypto.subtle.exportKey("raw", keyPair.publicKey),
  );
  const message = "challenge-abc|user-1|device-xyz";
  const sig = new Uint8Array(
    await crypto.subtle.sign(
      "Ed25519",
      keyPair.privateKey,
      new TextEncoder().encode(message),
    ),
  );

  const pubB64 = bytesToBase64(rawPub);
  const sigB64 = bytesToBase64(sig);

  assert(
    await verifyEd25519Signature(pubB64, message, sigB64),
    "Valid Ed25519 signature must pass",
  );
  assert(
    !(await verifyEd25519Signature(pubB64, "tampered|user-1|device-xyz", sigB64)),
    "Tampered message must fail Ed25519 verification",
  );

  const otherKeyPair = (await crypto.subtle.generateKey("Ed25519", true, [
    "sign",
    "verify",
  ])) as CryptoKeyPair;
  const otherPub = new Uint8Array(
    await crypto.subtle.exportKey("raw", otherKeyPair.publicKey),
  );
  assert(
    !(await verifyEd25519Signature(bytesToBase64(otherPub), message, sigB64)),
    "Different device public key must fail verification",
  );
});

Deno.test("Wayl status normalization maps official statuses accurately", () => {
  assert(normalizeWaylStatus("Created", null) === "pending", "Created -> pending");
  assert(normalizeWaylStatus("Pending", null) === "pending", "Pending -> pending");
  assert(normalizeWaylStatus("Processing", null) === "processing", "Processing -> processing");
  assert(normalizeWaylStatus("Complete", null) === "paid", "Complete -> paid");
  assert(normalizeWaylStatus("Delivered", null) === "paid", "Delivered -> paid");
  assert(normalizeWaylStatus("Pending", "Paid") === "paid", "Paid -> paid");
  assert(normalizeWaylStatus("Cancelled", null) === "cancelled", "Cancelled -> cancelled");
  assert(normalizeWaylStatus("Rejected", null) === "rejected", "Rejected -> rejected");
  assert(normalizeWaylStatus("Returned", null) === "refunded", "Returned -> refunded");
  assert(normalizeWaylStatus("Pending", "Failed") === "failed", "Failed -> failed");
});

Deno.test("extractWaylPayloadFields supports both flat webhook and nested data response", () => {
  const flat = extractWaylPayloadFields({
    referenceId: "PHX-100",
    status: "Complete",
    paymentStatus: "Paid",
    total: 150000,
    currency: "IQD",
    id: "tx_1",
  });
  assert(flat.referenceId === "PHX-100", "flat referenceId");
  assert(flat.total === 150000, "flat total");
  assert(flat.currency === "IQD", "flat currency");

  const nested = extractWaylPayloadFields({
    message: "ok",
    data: {
      referenceId: "PHX-200",
      status: "Cancelled",
      total: 15000,
      currency: "IQD",
      code: "code_2",
    },
  });
  assert(nested.referenceId === "PHX-200", "nested referenceId");
  assert(nested.status === "Cancelled", "nested status");
  assert(nested.transactionId === "code_2", "nested code fallback");
  assert(constantTimeEqualStrings("abc", "abc"), "constant-time equal");
});
