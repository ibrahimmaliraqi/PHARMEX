import { corsHeaders, errorResponse, jsonResponse } from "../_shared/cors.ts";
import { authenticateRequest } from "../_shared/supabase.ts";

const FIREBASE_PROJECT_ID = "dawexa-90727";
const FCM_TOPIC = "dawexa_all";
const ANDROID_CHANNEL_ID = "dawexa_notifications";

interface ServiceAccount {
  client_email: string;
  private_key: string;
  project_id?: string;
}

interface NotificationRequestBody {
  title?: unknown;
  body?: unknown;
  type?: unknown;
  url?: unknown;
}

function base64UrlEncode(input: Uint8Array | string): string {
  const bytes =
    typeof input === "string" ? new TextEncoder().encode(input) : input;
  let binary = "";
  for (const byte of bytes) {
    binary += String.fromCharCode(byte);
  }
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/g, "");
}

function pemToPkcs8Bytes(pem: string): Uint8Array {
  const normalized = pem
    .replace(/\\n/g, "\n")
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s+/g, "");
  const binary = atob(normalized);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes;
}

async function getFirebaseAccessToken(sa: ServiceAccount): Promise<string> {
  const nowSec = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const payload = base64UrlEncode(
    JSON.stringify({
      iss: sa.client_email,
      sub: sa.client_email,
      aud: "https://oauth2.googleapis.com/token",
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      iat: nowSec,
      exp: nowSec + 3600,
    }),
  );

  const signingInput = `${header}.${payload}`;
  const keyBytes = pemToPkcs8Bytes(sa.private_key);
  const cryptoKey = await crypto.subtle.importKey(
    "pkcs8",
    keyBytes.buffer as ArrayBuffer,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );

  const sigBuffer = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    cryptoKey,
    new TextEncoder().encode(signingInput),
  );
  const assertion = `${signingInput}.${base64UrlEncode(new Uint8Array(sigBuffer))}`;

  const tokenRes = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });

  if (!tokenRes.ok) {
    const errText = await tokenRes.text();
    throw new Error(`OAuth token exchange failed (${tokenRes.status}): ${errText}`);
  }

  const tokenData = (await tokenRes.json()) as { access_token?: string };
  if (!tokenData.access_token) {
    throw new Error("Missing access_token in Google OAuth response");
  }
  return tokenData.access_token;
}

function isValidHttpsUrl(raw: string): boolean {
  try {
    const parsed = new URL(raw);
    return parsed.protocol === "https:" && parsed.hostname.length > 0;
  } catch {
    return false;
  }
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return errorResponse("METHOD_NOT_ALLOWED", "Only POST is allowed", 405);
  }

  try {
    // 1. Authenticate caller via Supabase JWT
    const auth = await authenticateRequest(req);
    if (!auth) {
      return errorResponse(
        "UNAUTHORIZED",
        "Valid authenticated user JWT is required",
        401,
      );
    }

    // 2. Enforce platform admin privilege from trusted database row (never client input)
    const { data: profile, error: profileErr } = await auth.adminClient
      .from("profiles")
      .select("is_platform_admin")
      .eq("id", auth.userId)
      .maybeSingle();

    if (profileErr || profile?.is_platform_admin !== true) {
      await auth.adminClient.from("security_audit_logs").insert({
        user_id: auth.userId,
        action: "dawexa_broadcast_notification_denied",
        entity_type: "notification",
        details: { reason: "not_platform_admin" },
      });
      return errorResponse(
        "FORBIDDEN",
        "Only platform administrators can send broadcast notifications",
        403,
      );
    }

    // 3. Parse and validate input JSON
    const rawBody = (await req.json().catch(() => null)) as NotificationRequestBody | null;
    if (!rawBody || typeof rawBody !== "object") {
      return errorResponse("INVALID_JSON", "Request body must be a JSON object", 400);
    }

    if (typeof rawBody.title !== "string" || typeof rawBody.body !== "string") {
      return errorResponse(
        "INVALID_INPUT",
        "Both 'title' and 'body' must be non-empty strings",
        400,
      );
    }

    const title = rawBody.title.trim();
    const body = rawBody.body.trim();
    if (!title || title.length > 200) {
      return errorResponse(
        "INVALID_TITLE",
        "Title must be between 1 and 200 characters",
        400,
      );
    }
    if (!body || body.length > 1000) {
      return errorResponse(
        "INVALID_BODY",
        "Body must be between 1 and 1000 characters",
        400,
      );
    }

    if (rawBody.type !== undefined && typeof rawBody.type !== "string") {
      return errorResponse("INVALID_TYPE", "'type' must be a string", 400);
    }
    const type = ((rawBody.type as string | undefined) ?? "general").trim() || "general";
    if (type.length > 64) {
      return errorResponse("INVALID_TYPE", "'type' must be <= 64 characters", 400);
    }

    if (rawBody.url !== undefined && typeof rawBody.url !== "string") {
      return errorResponse("INVALID_URL", "'url' must be a string", 400);
    }
    const url = ((rawBody.url as string | undefined) ?? "").trim();
    if (url.length > 0 && !isValidHttpsUrl(url)) {
      return errorResponse(
        "INVALID_URL",
        "'url' must be a valid HTTPS URL",
        400,
      );
    }

    // 4. Load Firebase Service Account from Supabase Secrets
    const saRaw = Deno.env.get("DAWEXA_FIREBASE_SERVICE_ACCOUNT");
    if (!saRaw) {
      return errorResponse(
        "FIREBASE_NOT_CONFIGURED",
        "DAWEXA_FIREBASE_SERVICE_ACCOUNT secret is not configured",
        503,
      );
    }

    let serviceAccount: ServiceAccount;
    try {
      serviceAccount = JSON.parse(saRaw) as ServiceAccount;
      if (!serviceAccount.client_email || !serviceAccount.private_key) {
        throw new Error("Missing client_email or private_key");
      }
    } catch {
      return errorResponse(
        "INVALID_FIREBASE_SECRET",
        "DAWEXA_FIREBASE_SERVICE_ACCOUNT is not valid Service Account JSON",
        500,
      );
    }

    // 5. Send notification via Firebase HTTP v1 API
    const accessToken = await getFirebaseAccessToken(serviceAccount);
    const fcmEndpoint = `https://fcm.googleapis.com/v1/projects/${FIREBASE_PROJECT_ID}/messages:send`;

    const fcmRes = await fetch(fcmEndpoint, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        message: {
          topic: FCM_TOPIC,
          notification: { title, body },
          data: { title, body, type, url },
          android: {
            priority: "HIGH",
            notification: {
              channel_id: ANDROID_CHANNEL_ID,
            },
          },
          apns: {
            headers: {
              "apns-priority": "10",
            },
            payload: {
              aps: {
                sound: "default",
              },
            },
          },
        },
      }),
    });

    const fcmJson = await fcmRes.json().catch(() => ({}));
    if (!fcmRes.ok) {
      return errorResponse(
        "FCM_SEND_FAILED",
        "Firebase Cloud Messaging rejected the request",
        502,
        fcmJson as Record<string, unknown>,
      );
    }

    await auth.adminClient.from("security_audit_logs").insert({
      user_id: auth.userId,
      action: "dawexa_broadcast_notification_sent",
      entity_type: "notification",
      details: {
        topic: FCM_TOPIC,
        type,
        has_url: url.length > 0,
        fcm_response: fcmJson,
      },
    });

    return jsonResponse({
      success: true,
      projectId: FIREBASE_PROJECT_ID,
      topic: FCM_TOPIC,
      message: fcmJson,
    });
  } catch (err) {
    return errorResponse(
      "INTERNAL_ERROR",
      err instanceof Error ? err.message : "Unexpected error",
      500,
    );
  }
});
