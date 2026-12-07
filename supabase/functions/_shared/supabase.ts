import {
  createClient,
  type SupabaseClient,
} from "https://esm.sh/@supabase/supabase-js@2.49.1";

export interface AuthenticatedContext {
  userId: string;
  email: string;
  sessionId: string | null;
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

export function extractSessionIdFromVerifiedJwt(jwt: string): string | null {
  try {
    const parts = jwt.split(".");
    if (parts.length !== 3) return null;
    const base64 = parts[1].replace(/-/g, "+").replace(/_/g, "/");
    const padded = base64.padEnd(Math.ceil(base64.length / 4) * 4, "=");
    const payload = JSON.parse(atob(padded)) as Record<string, unknown>;
    const sid = typeof payload.session_id === "string" ? payload.session_id : null;
    if (
      sid &&
      /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(sid)
    ) {
      return sid;
    }
    return null;
  } catch {
    return null;
  }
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
  const sessionId = extractSessionIdFromVerifiedJwt(accessToken);

  return {
    userId: data.user.id,
    email: data.user.email ?? "",
    sessionId,
    accessToken,
    adminClient,
    userClient,
  };
}
