// POST /functions/v1/reset-password   (general admin only: AUTH-4)
// Body: { user_id, password }   user_id = public.users.id
import { corsHeaders, json, requireGeneralAdmin } from "../_shared/auth.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const gate = await requireGeneralAdmin(req);
  if (gate instanceof Response) return gate;
  const { admin } = gate;

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return json({ error: "Invalid JSON" }, 400);
  }

  const userId = typeof body.user_id === "string" ? body.user_id : "";
  const password = typeof body.password === "string" ? body.password : "";
  if (!userId) return json({ error: "user_id is required" }, 400);
  if (password.length < 6) return json({ error: "Password must be at least 6 characters" }, 400);

  const { data: user, error } = await admin
    .from("users")
    .select("auth_user_id")
    .eq("id", userId)
    .single();
  if (error || !user) return json({ error: "User not found" }, 404);
  if (!user.auth_user_id) return json({ error: "This user has no login" }, 400);

  const { error: updateError } = await admin.auth.admin.updateUserById(user.auth_user_id, { password });
  if (updateError) return json({ error: updateError.message }, 400);
  return json({ ok: true });
});
