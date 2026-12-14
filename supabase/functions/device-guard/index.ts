import { corsHeaders, errorResponse, jsonResponse } from "../_shared/cors.ts";
import { constantTimeEqualStrings } from "../_shared/crypto.ts";
import {
  authenticateRequest,
  createAnonAuthClient,
} from "../_shared/supabase.ts";

interface StatusRequest {
  action: "status";
}

interface VerifyOrRegisterRequest {
  action: "verify_or_register";
  deviceId: string;
  deviceName?: string;
  platform?: string;
  osVersion?: string;
  appVersion?: string;
}

interface RequestDeviceChangePayload {
  action: "request_device_change";
  deviceId: string;
  deviceName?: string;
  platform?: string;
  osVersion?: string;
  appVersion?: string;
}

interface VerifyDeviceChangePayload {
  action: "verify_device_change";
  requestId: string;
  otpCode: string;
  deviceId: string;
}

type GuardPayload =
  | StatusRequest
  | VerifyOrRegisterRequest
  | RequestDeviceChangePayload
  | VerifyDeviceChangePayload;

const DEVICE_CHANGE_TTL_MS = 10 * 60 * 1000;
const MAX_OTP_ATTEMPTS = 5;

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

      const { data: pendingChange } = await auth.adminClient
        .from("device_change_requests")
        .select("id, new_device_id, expires_at, status, created_at")
        .eq("user_id", auth.userId)
        .eq("status", "pending")
        .maybeSingle();

      return jsonResponse({
        hasActiveDevice: Boolean(activeDevice),
        device: activeDevice,
        pendingChange,
      });
    }

    if (body.action === "verify_or_register") {
      const deviceId = (body.deviceId ?? "").trim();
      if (deviceId.length < 4) {
        return errorResponse(
          "INVALID_DEVICE_ID",
          "Valid Stable Device ID is required",
          400,
        );
      }

      if (auth.deviceId && !constantTimeEqualStrings(auth.deviceId, deviceId)) {
        return errorResponse(
          "DEVICE_HEADER_MISMATCH",
          "Header device ID does not match payload",
          400,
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

      // Case 1: First login — register this Stable Device ID as the single bound device
      if (!activeDevice) {
        const nowIso = new Date().toISOString();
        const { data: inserted, error: insertError } = await auth.adminClient
          .from("pharmacy_devices")
          .insert({
            user_id: auth.userId,
            pharmacy_id: profile?.default_pharmacy_id ?? null,
            device_id: deviceId,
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
          device: inserted,
        });
      }

      // Case 2: Compare incoming Stable Device ID against the active registered device
      const matches = constantTimeEqualStrings(
        String(activeDevice.device_id),
        deviceId,
      );

      if (!matches) {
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
          },
        });

        return errorResponse(
          "DEVICE_UNAUTHORIZED",
          "This account is linked to another device.",
          403,
          {
            registeredDeviceName: activeDevice.device_name,
            registeredPlatform: activeDevice.platform,
          },
        );
      }

      // Matching Stable Device ID — allow immediate entry (handles re-login & reinstall)
      const nowIso = new Date().toISOString();
      const { data: updatedDevice } = await auth.adminClient
        .from("pharmacy_devices")
        .update({
          last_verified_at: nowIso,
          pharmacy_id:
            activeDevice.pharmacy_id ?? profile?.default_pharmacy_id ?? null,
          os_version: (body.osVersion ?? "").trim() || activeDevice.os_version,
          app_version:
            (body.appVersion ?? "").trim() || activeDevice.app_version,
        })
        .eq("id", activeDevice.id)
        .select(
          "id, device_id, device_name, platform, os_version, app_version, status, last_verified_at, created_at",
        )
        .single();

      return jsonResponse({
        status: "verified",
        verified: true,
        device: updatedDevice,
      });
    }

    if (body.action === "request_device_change") {
      const deviceId = (body.deviceId ?? "").trim();
      if (deviceId.length < 4) {
        return errorResponse(
          "INVALID_DEVICE_ID",
          "Valid Stable Device ID is required",
          400,
        );
      }
      if (!auth.email) {
        return errorResponse(
          "EMAIL_REQUIRED",
          "User account email is required for verification",
          400,
        );
      }

      const { data: activeDevice } = await auth.adminClient
        .from("pharmacy_devices")
        .select("device_id, pharmacy_id")
        .eq("user_id", auth.userId)
        .eq("status", "active")
        .maybeSingle();

      const { data: profile } = await auth.adminClient
        .from("profiles")
        .select("default_pharmacy_id")
        .eq("id", auth.userId)
        .maybeSingle();

      // Cancel any previous pending requests so only the latest request is valid
      await auth.adminClient
        .from("device_change_requests")
        .update({ status: "cancelled" })
        .eq("user_id", auth.userId)
        .eq("status", "pending");

      const nowMs = Date.now();
      const expiresAtIso = new Date(nowMs + DEVICE_CHANGE_TTL_MS).toISOString();

      const { data: createdRequest, error: insertErr } = await auth.adminClient
        .from("device_change_requests")
        .insert({
          user_id: auth.userId,
          pharmacy_id:
            activeDevice?.pharmacy_id ?? profile?.default_pharmacy_id ?? null,
          email: auth.email,
          old_device_id: activeDevice?.device_id ?? null,
          new_device_id: deviceId,
          new_device_name: (body.deviceName ?? "").trim() || "New Device",
          new_platform: (body.platform ?? "").trim() || "unknown",
          new_os_version: (body.osVersion ?? "").trim() || null,
          new_app_version: (body.appVersion ?? "").trim() || null,
          otp_sent_at: new Date(nowMs).toISOString(),
          expires_at: expiresAtIso,
          status: "pending",
        })
        .select("id, expires_at")
        .single();

      if (insertErr || !createdRequest) {
        return errorResponse(
          "REQUEST_CREATE_FAILED",
          insertErr?.message ?? "Could not create device change request",
          500,
        );
      }

      // Send 6-digit OTP to the user's registered email via Supabase Auth
      const otpClient = createAnonAuthClient();
      const { error: otpError } = await otpClient.auth.signInWithOtp({
        email: auth.email,
        options: {
          shouldCreateUser: false,
        },
      });

      if (otpError) {
        await auth.adminClient
          .from("device_change_requests")
          .update({ status: "cancelled" })
          .eq("id", createdRequest.id);

        const isRateLimit =
          otpError.message.toLowerCase().includes("rate limit") ||
          otpError.status === 429;
        return errorResponse(
          isRateLimit ? "OTP_RATE_LIMITED" : "OTP_SEND_FAILED",
          otpError.message,
          isRateLimit ? 429 : 502,
        );
      }

      await auth.adminClient.from("security_audit_logs").insert({
        pharmacy_id:
          activeDevice?.pharmacy_id ?? profile?.default_pharmacy_id ?? null,
        user_id: auth.userId,
        action: "device_change_otp_sent",
        entity_type: "device_change_request",
        entity_id: createdRequest.id,
        details: {
          new_device_id: deviceId,
          new_platform: body.platform ?? "unknown",
        },
      });

      return jsonResponse({
        requestId: createdRequest.id,
        email: auth.email,
        expiresAt: createdRequest.expires_at,
      });
    }

    if (body.action === "verify_device_change") {
      const requestId = (body.requestId ?? "").trim();
      const otpCode = (body.otpCode ?? "").trim();
      const deviceId = (body.deviceId ?? "").trim();

      if (!requestId || otpCode.length < 6 || deviceId.length < 4) {
        return errorResponse(
          "INVALID_INPUT",
          "Request ID, 6-digit verification code, and Device ID are required",
          400,
        );
      }

      const { data: changeReq } = await auth.adminClient
        .from("device_change_requests")
        .select("*")
        .eq("id", requestId)
        .eq("user_id", auth.userId)
        .maybeSingle();

      if (!changeReq) {
        return errorResponse(
          "DEVICE_CHANGE_REQUEST_NOT_FOUND",
          "Device change request not found",
          404,
        );
      }

      if (changeReq.status !== "pending") {
        return errorResponse(
          "DEVICE_CHANGE_ALREADY_USED",
          "This verification request has already been used or cancelled",
          409,
        );
      }

      if (new Date(changeReq.expires_at).getTime() <= Date.now()) {
        await auth.adminClient
          .from("device_change_requests")
          .update({ status: "expired" })
          .eq("id", changeReq.id);
        return errorResponse(
          "OTP_EXPIRED",
          "Verification code has expired. Please request a new code.",
          400,
        );
      }

      if (!constantTimeEqualStrings(String(changeReq.new_device_id), deviceId)) {
        return errorResponse(
          "DEVICE_ID_MISMATCH",
          "Device ID does not match the device that initiated this request",
          403,
        );
      }

      if (Number(changeReq.attempt_count ?? 0) >= MAX_OTP_ATTEMPTS) {
        await auth.adminClient
          .from("device_change_requests")
          .update({ status: "expired" })
          .eq("id", changeReq.id);
        return errorResponse(
          "TOO_MANY_ATTEMPTS",
          "Too many invalid attempts. Please request a new verification code.",
          429,
        );
      }

      // Increment attempt counter before verifying OTP
      await auth.adminClient
        .from("device_change_requests")
        .update({ attempt_count: Number(changeReq.attempt_count ?? 0) + 1 })
        .eq("id", changeReq.id);

      // Verify OTP on the server against Supabase Auth
      const verifyClient = createAnonAuthClient();
      const { data: verifyData, error: verifyError } =
        await verifyClient.auth.verifyOtp({
          email: auth.email,
          token: otpCode,
          type: "email",
        });

      if (
        verifyError ||
        !verifyData?.user ||
        verifyData.user.id !== auth.userId
      ) {
        return errorResponse(
          "INVALID_OTP",
          "Invalid or expired verification code",
          400,
        );
      }

      // Atomically swap active device inside PostgreSQL transaction
      const { data: newDevice, error: rpcError } = await auth.adminClient.rpc(
        "complete_device_change",
        {
          p_user_id: auth.userId,
          p_request_id: requestId,
          p_new_device_id: deviceId,
        },
      );

      if (rpcError) {
        return errorResponse(
          "DEVICE_CHANGE_FAILED",
          rpcError.message,
          400,
        );
      }

      return jsonResponse({
        status: "device_changed",
        verified: true,
        device: newDevice,
      });
    }

    return errorResponse("UNKNOWN_ACTION", "Unsupported device action", 400);
  } catch (err) {
    const message = err instanceof Error ? err.message : "Unexpected error";
    return errorResponse("INTERNAL_ERROR", message, 500);
  }
});
