export type NormalizedPaymentStatus =
  | "pending"
  | "processing"
  | "paid"
  | "failed"
  | "cancelled"
  | "rejected"
  | "refunded";

export function bytesToHex(bytes: Uint8Array): string {
  return Array.from(bytes)
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

export function base64ToBytes(b64: string): Uint8Array {
  const normalized = b64.replace(/-/g, "+").replace(/_/g, "/").trim();
  const padded = normalized.padEnd(Math.ceil(normalized.length / 4) * 4, "=");
  const binary = atob(padded);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes;
}

export function bytesToBase64(bytes: Uint8Array): string {
  let binary = "";
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary);
}

function toBufferSource(bytes: Uint8Array): Uint8Array<ArrayBuffer> {
  return new Uint8Array(bytes);
}

export async function sha256Hex(input: string | Uint8Array): Promise<string> {
  const data = typeof input === "string"
    ? new TextEncoder().encode(input)
    : toBufferSource(input);
  const digest = await crypto.subtle.digest("SHA-256", data);
  return bytesToHex(new Uint8Array(digest));
}

export function constantTimeEqualBytes(a: Uint8Array, b: Uint8Array): boolean {
  if (a.length !== b.length) {
    return false;
  }
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff === 0;
}

export function constantTimeEqualStrings(a: string, b: string): boolean {
  const encoder = new TextEncoder();
  return constantTimeEqualBytes(encoder.encode(a), encoder.encode(b));
}

export async function computeHmacSha256Hex(
  secret: string,
  rawBodyBytes: Uint8Array,
): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "HMAC",
    key,
    toBufferSource(rawBodyBytes),
  );
  return bytesToHex(new Uint8Array(signature));
}

export async function verifyWaylWebhookSignature(
  rawBodyBytes: Uint8Array,
  signatureHeader: string | null,
  webhookSecret: string,
): Promise<boolean> {
  if (!signatureHeader || !webhookSecret) {
    return false;
  }
  const normalizedHeader = signatureHeader.trim().toLowerCase();
  if (!/^[0-9a-f]{64}$/.test(normalizedHeader)) {
    return false;
  }
  const computedHex = await computeHmacSha256Hex(webhookSecret, rawBodyBytes);
  return constantTimeEqualStrings(computedHex, normalizedHeader);
}

export async function verifyEd25519Signature(
  publicKeyBase64: string,
  message: string,
  signatureBase64: string,
): Promise<boolean> {
  try {
    const pubBytes = base64ToBytes(publicKeyBase64);
    const sigBytes = base64ToBytes(signatureBase64);
    if (pubBytes.length !== 32 || sigBytes.length !== 64) {
      return false;
    }
    const cryptoKey = await crypto.subtle.importKey(
      "raw",
      toBufferSource(pubBytes),
      "Ed25519",
      false,
      ["verify"],
    );
    return await crypto.subtle.verify(
      "Ed25519",
      cryptoKey,
      toBufferSource(sigBytes),
      new TextEncoder().encode(message),
    );
  } catch {
    return false;
  }
}

export function generateSecureTokenHex(byteLength = 32): string {
  const bytes = new Uint8Array(byteLength);
  crypto.getRandomValues(bytes);
  return bytesToHex(bytes);
}

/**
 * Maps official Wayl link status (`Created`, `Pending`, `Processing`, `Complete`,
 * `Delivered`, `Cancelled`, `Rejected`, `Returned`) and webhook `paymentStatus`
 * (`Paid`, `Failed`, etc.) to our normalized internal payment status model.
 */
export function normalizeWaylStatus(
  waylStatus?: string | null,
  waylPaymentStatus?: string | null,
): NormalizedPaymentStatus {
  const pStatus = (waylPaymentStatus ?? "").trim().toLowerCase();
  const lStatus = (waylStatus ?? "").trim().toLowerCase();

  if (pStatus === "paid") {
    return "paid";
  }
  if (pStatus === "failed") {
    return "failed";
  }
  if (pStatus === "refunded") {
    return "refunded";
  }

  switch (lStatus) {
    case "complete":
    case "completed":
    case "delivered":
    case "paid":
      return "paid";
    case "processing":
      return "processing";
    case "cancelled":
    case "canceled":
      return "cancelled";
    case "rejected":
      return "rejected";
    case "returned":
    case "refunded":
      return "refunded";
    case "failed":
      return "failed";
    case "created":
    case "pending":
    default:
      return "pending";
  }
}
