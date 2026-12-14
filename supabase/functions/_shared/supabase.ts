import {
  createClient,
  type SupabaseClient,
} from "https://esm.sh/@supabase/supabase-js@2.49.1";

export interface AuthenticatedContext {
  userId: string;
  email: string;
  deviceId: string | null;
  accessToken: string;
  adminClient: SupabaseClient;
  userClient: SupabaseClient;
}

export function createAdminClient(): SupabaseClient {
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) {
    throw new Error("Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY");
  }
  return createClient(supabaseUrl, serviceRoleKey, {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
    },
  });
}

export function createAnonAuthClient(): SupabaseClient {
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  if (!supabaseUrl || !anonKey) {
    throw new Error("Missing SUPABASE_URL or SUPABASE_ANON_KEY");
  }
  return createClient(supabaseUrl, anonKey, {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
    },
  });
}

export function createUserClient(accessToken: string): SupabaseClient {
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  if (!supabaseUrl || !anonKey) {
    throw new Error("Missing SUPABASE_URL or SUPABASE_ANON_KEY");
  }
  return createClient(supabaseUrl, anonKey, {
    global: {
      headers: {
        Authorization: `Bearer ${accessToken}`,
      },
    },
    auth: {
      persistSession: false,
      autoRefreshToken: false,
    },
  });
}

export function extractDeviceId(req: Request): string | null {
  const raw = req.headers.get("x-device-id")?.trim();
  return raw && raw.length >= 4 ? raw : null;
}

export async function verifyActiveDevice(
  adminClient: SupabaseClient,
  userId: string,
  deviceId: string | null,
): Promise<boolean> {
  if (!deviceId) return false;
  const { data } = await adminClient
    .from("pharmacy_devices")
    .select("id")
    .eq("user_id", userId)
    .eq("device_id", deviceId)
    .eq("status", "active")
    .maybeSingle();
  return Boolean(data);
}

export async function authenticateRequest(
  req: Request,
): Promise<AuthenticatedContext | null> {
  const authHeader = req.headers.get("Authorization") ?? "";
  if (!authHeader.startsWith("Bearer ")) {
    return null;
  }
  const accessToken = authHeader.slice(7).trim();
  if (!accessToken) return null;

  const userClient = createUserClient(accessToken);
  const { data, error } = await userClient.auth.getUser(accessToken);
  if (error || !data?.user) {
    return null;
  }

  const adminClient = createAdminClient();
  const deviceId = extractDeviceId(req);

  return {
    userId: data.user.id,
    email: data.user.email ?? "",
    deviceId,
    accessToken,
    adminClient,
    userClient,
  };
}
