// Shared helpers for Rond Edge Functions.
import { createClient, SupabaseClient } from "npm:@supabase/supabase-js@2";

export const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

/**
 * Supabase is replacing the legacy anon/service_role keys with publishable/secret keys.
 * Edge Functions get both: a JSON map (new) and a single value (legacy). Prefer the new one.
 */
function pickKey(newJsonVar: string, legacyVar: string): string {
  const raw = Deno.env.get(newJsonVar);
  if (raw) {
    try {
      const map = JSON.parse(raw) as Record<string, string>;
      const key = map["default"] ?? Object.values(map)[0];
      if (typeof key === "string" && key) return key;
    } catch (_) {
      // fall through to the legacy variable
    }
  }
  return Deno.env.get(legacyVar) ?? "";
}

/** Digits only, 6 to 15 long (matches the users.phone check constraint). */
export function normalizePhone(raw: unknown): string | null {
  if (typeof raw !== "string") return null;
  const digits = raw.replace(/\D/g, "");
  return /^[0-9]{6,15}$/.test(digits) ? digits : null;
}

/** Internal login email derived from the phone number (AUTH-1). Users never see it. */
export const authEmail = (phone: string): string => `${phone}@rond.local`;

/**
 * Verifies the caller is an active general admin (asks the database, so the rule lives in
 * one place) and returns a service-role client for the privileged work.
 * Returns a Response when the caller is not allowed.
 */
export async function requireGeneralAdmin(
  req: Request,
): Promise<{ admin: SupabaseClient } | Response> {
  const authHeader = req.headers.get("Authorization");
  if (!authHeader) return json({ error: "Missing Authorization header" }, 401);

  const url = Deno.env.get("SUPABASE_URL")!;
  const anonKey = pickKey("SUPABASE_PUBLISHABLE_KEYS", "SUPABASE_ANON_KEY");
  const serviceKey = pickKey("SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY");

  const caller = createClient(url, anonKey, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false },
  });
  const { data, error } = await caller.rpc("is_general_admin");
  if (error || data !== true) return json({ error: "Forbidden" }, 403);

  const admin = createClient(url, serviceKey, { auth: { persistSession: false } });
  return { admin };
}

/**
 * Verifies the caller has an active app user row and returns the caller's user id,
 * auth_user_id, and a service-role client.
 */
export async function requireAuthenticatedUser(
  req: Request,
): Promise<{ admin: SupabaseClient; appUserId: string; authUserId: string } | Response> {
  const authHeader = req.headers.get("Authorization");
  if (!authHeader) return json({ error: "Missing Authorization header" }, 401);

  const url = Deno.env.get("SUPABASE_URL")!;
  const anonKey = pickKey("SUPABASE_PUBLISHABLE_KEYS", "SUPABASE_ANON_KEY");
  const serviceKey = pickKey("SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY");

  const caller = createClient(url, anonKey, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false },
  });
  const { data: appUserId, error: rpcError } = await caller.rpc("current_app_user_id");
  if (rpcError || typeof appUserId !== "string" || !appUserId) {
    return json({ error: "Unauthorized" }, 401);
  }

  const admin = createClient(url, serviceKey, { auth: { persistSession: false } });
  const { data: userRow, error: rowError } = await admin
    .from("users")
    .select("auth_user_id")
    .eq("id", appUserId)
    .single();
  if (rowError || !userRow?.auth_user_id) {
    return json({ error: "Unauthorized" }, 401);
  }

  return { admin, appUserId, authUserId: userRow.auth_user_id as string };
}
