import { corsHeaders, jsonResponse } from "../_shared/cors.ts";
import { createAdminClient } from "../_shared/supabase.ts";

interface AppUpdateConfigRow {
  platform: string;
  latest_version: string;
  minimum_supported_version: string;
  force_update: boolean;
  update_url: string;
  release_notes_ar: string;
  release_notes_en: string;
  optional_prompt_interval_hours: number;
  enabled: boolean;
  updated_at: string;
}

function parseSemVer(raw: string): [number, number, number] | null {
  const cleaned = raw.trim().replace(/^v/i, "").split("+")[0].split("-")[0];
  if (!cleaned) return null;
  const parts = cleaned.split(".");
  if (parts.length === 0 || parts.length > 3) return null;
  const nums: number[] = [];
  for (const p of parts) {
    if (!/^\d+$/.test(p)) return null;
    nums.push(Number.parseInt(p, 10));
  }
  while (nums.length < 3) nums.push(0);
  return [nums[0], nums[1], nums[2]];
}

function compareSemVer(a: string, b: string): number {
  const va = parseSemVer(a);
  const vb = parseSemVer(b);
  if (!va || !vb) return 0;
  for (let i = 0; i < 3; i++) {
    if (va[i] < vb[i]) return -1;
    if (va[i] > vb[i]) return 1;
  }
  return 0;
}

function isValidHttpUrl(raw: string): boolean {
  const trimmed = raw.trim();
  if (!trimmed) return false;
  try {
    const parsed = new URL(trimmed);
    return (
      (parsed.protocol === "https:" || parsed.protocol === "http:") &&
      parsed.hostname.length > 0
    );
  } catch {
    return false;
  }
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    let platform = "all";
    let currentVersion = "";

    if (req.method === "POST") {
      const body = (await req.json().catch(() => ({}))) as {
        platform?: string;
        currentVersion?: string;
      };
      platform = (body.platform ?? "all").trim().toLowerCase() || "all";
      currentVersion = (body.currentVersion ?? "").trim();
    } else {
      const url = new URL(req.url);
      platform =
        (url.searchParams.get("platform") ?? "all").trim().toLowerCase() ||
        "all";
      currentVersion = (url.searchParams.get("currentVersion") ?? "").trim();
    }

    const allowedPlatforms = new Set([
      "all",
      "android",
      "ios",
      "web",
      "windows",
    ]);
    const requestedPlatform = allowedPlatforms.has(platform) ? platform : "all";

    const adminClient = createAdminClient();
    const { data: rows, error } = await adminClient
      .from("app_update_configs")
      .select("*")
      .in("platform", [requestedPlatform, "all"]);

    if (error) {
      return jsonResponse(
        { enabled: false, error: "CONFIG_FETCH_FAILED" },
        200,
      );
    }

    const list = (rows ?? []) as AppUpdateConfigRow[];
    const config =
      list.find((r) => r.platform === requestedPlatform) ??
      list.find((r) => r.platform === "all") ??
      null;

    if (!config || !config.enabled) {
      return jsonResponse({
        enabled: false,
        latestVersion: config?.latest_version ?? "1.0.0",
        minimumSupportedVersion: config?.minimum_supported_version ?? "1.0.0",
        forceUpdate: false,
        updateUrl: config?.update_url ?? "",
        releaseNotesAr: config?.release_notes_ar ?? "",
        releaseNotesEn: config?.release_notes_en ?? "",
        optionalPromptIntervalHours:
          config?.optional_prompt_interval_hours ?? 24,
        updateAvailable: false,
        isForceUpdate: false,
      });
    }

    const validUrl = isValidHttpUrl(config.update_url);
    const hasCurrent = parseSemVer(currentVersion) !== null;
    const belowMin = hasCurrent
      ? compareSemVer(currentVersion, config.minimum_supported_version) < 0
      : false;
    const belowLatest = hasCurrent
      ? compareSemVer(currentVersion, config.latest_version) < 0
      : false;

    const updateAvailable = validUrl && (belowMin || belowLatest);
    const isForceUpdate =
      validUrl && (belowMin || (belowLatest && Boolean(config.force_update)));

    return jsonResponse({
      enabled: true,
      platform: config.platform,
      latestVersion: config.latest_version,
      minimumSupportedVersion: config.minimum_supported_version,
      forceUpdate: Boolean(config.force_update),
      updateUrl: config.update_url,
      releaseNotesAr: config.release_notes_ar,
      releaseNotesEn: config.release_notes_en,
      optionalPromptIntervalHours: config.optional_prompt_interval_hours,
      hasValidUrl: validUrl,
      updateAvailable,
      isForceUpdate,
      updatedAt: config.updated_at,
    });
  } catch {
    return jsonResponse({ enabled: false, error: "UNEXPECTED_ERROR" }, 200);
  }
});
