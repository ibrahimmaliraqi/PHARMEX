import { corsHeaders, errorResponse, jsonResponse } from "../_shared/cors.ts";
import {
  computeHmacSha256Hex,
  constantTimeEqualStrings,
  generateSecureTokenHex,
  sha256Hex,
  verifyEd25519Signature,
} from "../_shared/crypto.ts";
import { authenticateRequest } from "../_shared/supabase.ts";

interface ChallengeRequest {
  action: "challenge";
}

interface VerifyOrRegisterRequest {
  action: "verify_or_register";
  deviceId: string;
  devicePublicKey: string;
  deviceFingerprintHash: string;
  deviceToken?: string;
  deviceName?: string;
  platform?: string;
  osVersion?: string;
  appVersion?: string;
  challenge: string;
  challengeProof: string;
  signature: string;
}

interface RecoveryRequestPayload {
  action: "request_recovery";
  deviceId: string;
  deviceName?: string;
  platform?: string;
  deviceFingerprintHash?: string;
  reason: string;
}

interface StatusRequest {
  action: "status";
}

type GuardPayload =
  | ChallengeRequest
  | VerifyOrRegisterRequest
  | RecoveryRequestPayload
  | StatusRequest;

const CHALLENGE_TTL_MS = 2 * 60 * 1000;

async function buildChallengeProof(
  secret: string,
  userId: string,
  sessionId: string,
  challenge: string,
  expiresAtMs: number,
): Promise<string> {
  const payload = `${userId}|${sessionId}|${challenge}|${expiresAtMs}`;
  const sig = await computeHmacSha256Hex(
    secret,
    new TextEncoder().encode(payload),
  );
  return `${expiresAtMs}.${sig}`;
}

async function verifyChallengeProof(
  secret: string,
  userId: string,
  sessionId: string,
  challenge: string,
  proof: string,
): Promise<boolean> {
  const parts = proof.split(".");
  if (parts.length !== 2) return false;
  const expiresAtMs = Number(parts[0]);
  if (!Number.isFinite(expiresAtMs) || Date.now() > expiresAtMs) {
    return false;
  }
  const expected = await buildChallengeProof(
    secret,
    userId,
    sessionId,
    challenge,
    expiresAtMs,
  );
  return constantTimeEqualStrings(expected, proof);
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
    if (!auth) {
      return errorResponse("UNAUTHENTICATED", "Valid session required", 401);
    }
    if (!auth.sessionId) {
      return errorResponse(
        "INVALID_SESSION",
        "Session identifier missing from JWT",
        401,
      );
    }

    const serviceSecret = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
    const body = (await req.json()) as GuardPayload;

    if (body.action === "status") {
      const { data: activeDevice } = await auth.adminClient
        .from("pharmacy_devices")
        .select(
          "id, device_id, device_name, platform, os_version, app_version, status, last_verified_at, created_at",
        )
        .eq("user_id", auth.userId)
        .eq("status", "active")
        .maybeSingle();

      const { data: latestRecovery } = await auth.adminClient
        .from("device_recovery_requests")
        .select(
          "id, requested_device_id, requested_device_name, requested_platform, status, admin_notes, created_at, reviewed_at",
        )
        .eq("user_id", auth.userId)
        .order("created_at", { ascending: false })
        .limit(1)
        .maybeSingle();

      return jsonResponse({
        hasActiveDevice: Boolean(activeDevice),
        device: activeDevice,
        latestRecovery,
      });
    }

    if (body.action === "challenge") {
      const challenge = generateSecureTokenHex(32);
      const expiresAtMs = Date.now() + CHALLENGE_TTL_MS;
      const challengeProof = await buildChallengeProof(
        serviceSecret,
        auth.userId,
        auth.sessionId,
        challenge,
        expiresAtMs,
      );

      const { data: activeDevice } = await auth.adminClient
        .from("pharmacy_devices")
        .select("id, device_id, device_name, platform")
        .eq("user_id", auth.userId)
        .eq("status", "active")
        .maybeSingle();

      if (activeDevice) {
        await auth.adminClient
          .from("pharmacy_devices")
          .update({
            pending_challenge: challenge,
            pending_challenge_expires_at: new Date(expiresAtMs).toISOString(),
          })
          .eq("id", activeDevice.id);
      }

      return jsonResponse({
        challenge,
        challengeProof,
        expiresAt: new Date(expiresAtMs).toISOString(),
        hasActiveDevice: Boolean(activeDevice),
        registeredDeviceName: activeDevice?.device_name ?? null,
        registeredPlatform: activeDevice?.platform ?? null,
      });
    }

    if (body.action === "request_recovery") {
      const deviceId = (body.deviceId ?? "").trim();
      const reason = (body.reason ?? "").trim();
      if (deviceId.length < 8 || reason.length < 3) {
        return errorResponse(
          "INVALID_INPUT",
          "Device ID and recovery reason are required",
          400,
        );
      }

      const { data: profile } = await auth.adminClient
        .from("profiles")
        .select("default_pharmacy_id")
        .eq("id", auth.userId)
        .maybeSingle();

      const { data: existingPending } = await auth.adminClient
        .from("device_recovery_requests")
        .select("id, status, created_at")
        .eq("user_id", auth.userId)
        .eq("status", "pending")
        .maybeSingle();

      if (existingPending) {
        return jsonResponse({
          alreadyPending: true,
          request: existingPending,
        });
      }

      const { data: created, error: insertErr } = await auth.adminClient
        .from("device_recovery_requests")
        .insert({
          user_id: auth.userId,
          pharmacy_id: profile?.default_pharmacy_id ?? null,
          requested_device_id: deviceId,
          requested_device_name: (body.deviceName ?? "").trim() || null,
          requested_platform: (body.platform ?? "").trim() || null,
          requested_fingerprint_hash:
            (body.deviceFingerprintHash ?? "").trim() || null,
          reason,
          status: "pending",
        })
        .select("id, status, created_at")
        .single();

      if (insertErr) {
        return errorResponse("RECOVERY_FAILED", insertErr.message, 400);
      }

      await auth.adminClient.from("security_audit_logs").insert({
        pharmacy_id: profile?.default_pharmacy_id ?? null,
        user_id: auth.userId,
        action: "device_recovery_requested",
        entity_type: "device_recovery_request",
        entity_id: created.id,
        details: {
          requested_device_id: deviceId,
          requested_platform: body.platform ?? "unknown",
        },
      });

      return jsonResponse({
        alreadyPending: false,
        request: created,
      });
    }

    if (body.action === "verify_or_register") {
      const deviceId = (body.deviceId ?? "").trim();
      const devicePublicKey = (body.devicePublicKey ?? "").trim();
      const fingerprintHash = (body.deviceFingerprintHash ?? "").trim();
      const deviceToken = (body.deviceToken ?? "").trim();
      const challenge = (body.challenge ?? "").trim();
      const challengeProof = (body.challengeProof ?? "").trim();
      const signature = (body.signature ?? "").trim();

      if (
        deviceId.length < 8 ||
        !devicePublicKey ||
        !fingerprintHash ||
        !challenge ||
        !challengeProof ||
        !signature
      ) {
        return errorResponse(
          "INVALID_DEVICE_PAYLOAD",
          "Incomplete device verification payload",
          400,
        );
      }

      const proofOk = await verifyChallengeProof(
        serviceSecret,
        auth.userId,
        auth.sessionId,
        challenge,
        challengeProof,
      );
      if (!proofOk) {
        return errorResponse(
          "INVALID_CHALLENGE",
          "Challenge expired or invalid",
          401,
        );
      }

      const signedMessage = `${challenge}|${auth.userId}|${deviceId}`;
      const sigOk = await verifyEd25519Signature(
        devicePublicKey,
        signedMessage,
        signature,
      );
      if (!sigOk) {
        return errorResponse(
          "INVALID_DEVICE_SIGNATURE",
          "Cryptographic device proof verification failed",
          403,
        );
      }

      const { data: profile } = await auth.adminClient
        .from("profiles")
        .select("default_pharmacy_id")
        .eq("id", auth.userId)
        .maybeSingle();

      const { data: activeDevice } = await auth.adminClient
        .from("pharmacy_devices")
        .select("*")
        .eq("user_id", auth.userId)
        .eq("status", "active")
        .maybeSingle();

      // Case 1: First login — register this single authorized device
      if (!activeDevice) {
        const rawDeviceToken = generateSecureTokenHex(32);
        const tokenHash = await sha256Hex(rawDeviceToken);
        const nowIso = new Date().toISOString();

        const { data: inserted, error: insertError } = await auth.adminClient
          .from("pharmacy_devices")
          .insert({
            user_id: auth.userId,
            pharmacy_id: profile?.default_pharmacy_id ?? null,
            device_id: deviceId,
            device_public_key: devicePublicKey,
            device_fingerprint_hash: fingerprintHash,
            device_token_hash: tokenHash,
            device_name: (body.deviceName ?? "").trim() || "Primary Device",
            platform: (body.platform ?? "").trim() || "unknown",
            os_version: (body.osVersion ?? "").trim() || null,
            app_version: (body.appVersion ?? "").trim() || null,
            status: "active",
            last_verified_at: nowIso,
          })
          .select(
            "id, device_id, device_name, platform, os_version, app_version, status, last_verified_at, created_at",
          )
          .single();

        if (insertError) {
          return errorResponse(
            "DEVICE_REGISTRATION_CONFLICT",
            "Device already registered for this account",
            409,
          );
        }

        await auth.adminClient.from("verified_device_sessions").upsert(
          {
            user_id: auth.userId,
            device_record_id: inserted.id,
            auth_session_id: auth.sessionId,
            verified_at: nowIso,
            last_seen_at: nowIso,
            revoked_at: null,
          },
          { onConflict: "auth_session_id" },
        );

        await auth.adminClient.from("security_audit_logs").insert({
          pharmacy_id: profile?.default_pharmacy_id ?? null,
          user_id: auth.userId,
          action: "device_registered",
          entity_type: "pharmacy_device",
          entity_id: inserted.id,
          details: {
            device_id: deviceId,
            platform: inserted.platform,
            device_name: inserted.device_name,
          },
        });

        return jsonResponse({
          status: "registered",
          verified: true,
          deviceToken: rawDeviceToken,
          device: inserted,
        });
      }

      // Case 2: Account already bound — enforce strict cryptographic & DB validation
      const pendingChallenge = String(activeDevice.pending_challenge ?? "");
      const pendingExpiry = activeDevice.pending_challenge_expires_at
        ? new Date(activeDevice.pending_challenge_expires_at).getTime()
        : 0;

      // Clear challenge immediately so it cannot be replayed
      await auth.adminClient
        .from("pharmacy_devices")
        .update({
          pending_challenge: null,
          pending_challenge_expires_at: null,
        })
        .eq("id", activeDevice.id);

      const challengeMatchesDb =
        pendingChallenge.length > 0 &&
        constantTimeEqualStrings(pendingChallenge, challenge) &&
        Date.now() <= pendingExpiry;

      const deviceIdMatches = constantTimeEqualStrings(
        String(activeDevice.device_id),
        deviceId,
      );
      const publicKeyMatches = constantTimeEqualStrings(
        String(activeDevice.device_public_key),
        devicePublicKey,
      );
      const tokenHashMatches =
        deviceToken.length > 0 &&
        constantTimeEqualStrings(
          String(activeDevice.device_token_hash),
          await sha256Hex(deviceToken),
        );

      const authorized =
        challengeMatchesDb &&
        deviceIdMatches &&
        publicKeyMatches &&
        tokenHashMatches;

      if (!authorized) {
        await auth.adminClient
          .from("verified_device_sessions")
          .update({ revoked_at: new Date().toISOString() })
          .eq("auth_session_id", auth.sessionId);

        await auth.adminClient.from("security_audit_logs").insert({
          pharmacy_id:
            activeDevice.pharmacy_id ?? profile?.default_pharmacy_id ?? null,
          user_id: auth.userId,
          action: "device_login_rejected",
          entity_type: "pharmacy_device",
          entity_id: activeDevice.id,
          details: {
            attempted_device_id: deviceId,
            attempted_platform: body.platform ?? "unknown",
            attempted_device_name: body.deviceName ?? "unknown",
            device_id_matches: deviceIdMatches,
            public_key_matches: publicKeyMatches,
            token_matches: tokenHashMatches,
            challenge_matches_db: challengeMatchesDb,
          },
        });

        // Keep verified_device_sessions unverified (revoked) so RLS blocks all data access,
        // while permitting the user to submit a controlled recovery request on DeviceBlockedPage.
        return errorResponse(
          "DEVICE_UNAUTHORIZED",
          "This account is bound to another device.",
          403,
          {
            registeredDeviceName: activeDevice.device_name,
            registeredPlatform: activeDevice.platform,
            sameFingerprintReinstall: constantTimeEqualStrings(
              String(activeDevice.device_fingerprint_hash),
              fingerprintHash,
            ),
          },
        );
      }

      const nowIso = new Date().toISOString();
      const { data: updatedDevice } = await auth.adminClient
        .from("pharmacy_devices")
        .update({
          last_verified_at: nowIso,
          pharmacy_id:
            activeDevice.pharmacy_id ?? profile?.default_pharmacy_id ?? null,
          os_version:
            (body.osVersion ?? "").trim() || activeDevice.os_version,
          app_version:
            (body.appVersion ?? "").trim() || activeDevice.app_version,
        })
        .eq("id", activeDevice.id)
        .select(
          "id, device_id, device_name, platform, os_version, app_version, status, last_verified_at, created_at",
        )
        .single();

      await auth.adminClient.from("verified_device_sessions").upsert(
        {
          user_id: auth.userId,
          device_record_id: activeDevice.id,
          auth_session_id: auth.sessionId,
          verified_at: nowIso,
          last_seen_at: nowIso,
          revoked_at: null,
        },
        { onConflict: "auth_session_id" },
      );

      return jsonResponse({
        status: "verified",
        verified: true,
        device: updatedDevice,
      });
    }

    return errorResponse("UNKNOWN_ACTION", "Unsupported device action", 400);
  } catch (err) {
    const message = err instanceof Error ? err.message : "Unexpected error";
    return errorResponse("INTERNAL_ERROR", message, 500);
  }
});
