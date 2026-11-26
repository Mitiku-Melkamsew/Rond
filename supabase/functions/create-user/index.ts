// POST /functions/v1/create-user   (general admin only: USR-1, AUTH-3, AUTH-5)
// Body: { first_name?, last_name?, name?, phone, has_smartphone, password?, is_general_admin? }
// - Smartphone users and general admins get a login (password required, min 6 characters).
// - Basic-phone guards get only a users row (no login).
import { authEmail, corsHeaders, json, normalizePhone, requireGeneralAdmin } from "../_shared/auth.ts";

const normalizeName = (raw: unknown): string =>
  typeof raw === "string" ? raw.trim().replace(/\s+/g, " ").toLowerCase() : "";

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

  let firstName = normalizeName(body.first_name);
  let lastName = normalizeName(body.last_name);
  const rawName = normalizeName(body.name);
  if (!firstName && !lastName && rawName) {
    const parts = rawName.split(" ");
    firstName = parts[0] ?? "";
    lastName = parts.slice(1).join(" ");
  }
  const name = [firstName, lastName].filter(Boolean).join(" ").trim() || rawName;
  const phone = normalizePhone(body.phone);
  const hasSmartphone = body.has_smartphone === true;
  const isGeneralAdmin = body.is_general_admin === true;
  const password = typeof body.password === "string" ? body.password : "";

  if (!firstName && !name) return json({ error: "First name is required" }, 400);
  if (!phone) return json({ error: "Phone must be 6 to 15 digits" }, 400);
  if (isGeneralAdmin && !hasSmartphone) {
    return json({ error: "A general admin must have a smartphone" }, 400);
  }
  if (hasSmartphone && password.length < 6) {
    return json({ error: "Password of at least 6 characters is required" }, 400);
  }

  let authUserId: string | null = null;
  if (hasSmartphone) {
    const { data, error } = await admin.auth.admin.createUser({
      email: authEmail(phone),
      password,
      email_confirm: true,
    });
    if (error || !data.user) {
      return json({ error: error?.message ?? "Could not create login" }, 400);
    }
    authUserId = data.user.id;
  }

  const { data: row, error: insertError } = await admin
    .from("users")
    .insert({
      first_name: firstName,
      last_name: lastName,
      name,
      phone,
      has_smartphone: hasSmartphone,
      is_general_admin: isGeneralAdmin,
      auth_user_id: authUserId,
    })
    .select()
    .single();

  if (insertError) {
    // roll back the login so no orphan account remains
    if (authUserId) await admin.auth.admin.deleteUser(authUserId);
    return json({ error: insertError.message }, 400);
  }
  return json({ user: row }, 201);
});
