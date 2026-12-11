// POST /functions/v1/update-user   (general admin only)
// Body: { user_id, first_name, last_name, name, phone, has_smartphone,
//         is_general_admin, is_active }      user_id = public.users.id
//
// Saves the profile row AND keeps the sign-in email in step with the phone number.
// The app signs in with `<phone digits>@rond.local` (AUTH-1). If only public.users.phone
// were updated, the person could no longer sign in ("wrong phone or password"), because
// the Auth email would still hold the old number. Saving a user again also repairs an
// account whose Auth email is already out of step.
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

  const userId = typeof body.user_id === "string" ? body.user_id : "";
  if (!userId) return json({ error: "user_id is required" }, 400);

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
  const isActive = body.is_active !== false;

  if (!firstName && !name) return json({ error: "First name is required" }, 400);
  if (!phone) return json({ error: "Phone must be 6 to 15 digits" }, 400);
  if (isGeneralAdmin && !hasSmartphone) {
    return json({ error: "A general admin must have a smartphone" }, 400);
  }

  const { data: current, error: findError } = await admin
    .from("users")
    .select("id, phone, auth_user_id")
    .eq("id", userId)
    .single();
  if (findError || !current) return json({ error: "User not found" }, 404);

  if (current.phone !== phone) {
    const { data: taken } = await admin
      .from("users")
      .select("id")
      .eq("phone", phone)
      .neq("id", userId)
      .limit(1);
    if (taken && taken.length > 0) {
      return json({ error: "This phone number is already used by another user" }, 409);
    }
  }

  // Keep the sign-in email equal to the phone number (also repairs an earlier mismatch).
  let previousEmail: string | null = null;
  let emailChanged = false;
  if (current.auth_user_id) {
    const { data: authUser, error: authError } = await admin.auth.admin.getUserById(
      current.auth_user_id,
    );
    if (authError || !authUser?.user) {
      return json({ error: authError?.message ?? "Could not read the login" }, 400);
    }
    previousEmail = authUser.user.email ?? null;
    const wanted = authEmail(phone);
    if (previousEmail !== wanted) {
      const { error: emailError } = await admin.auth.admin.updateUserById(current.auth_user_id, {
        email: wanted,
        email_confirm: true,
      });
      if (emailError) return json({ error: emailError.message }, 400);
      emailChanged = true;
    }
  }

  const { data: row, error: updateError } = await admin
    .from("users")
    .update({
      first_name: firstName,
      last_name: lastName,
      name,
      phone,
      has_smartphone: hasSmartphone,
      is_general_admin: isGeneralAdmin,
      is_active: isActive,
    })
    .eq("id", userId)
    .select()
    .single();

  if (updateError) {
    // Put the sign-in email back so the old phone number still works.
    if (emailChanged && current.auth_user_id && previousEmail) {
      await admin.auth.admin.updateUserById(current.auth_user_id, {
        email: previousEmail,
        email_confirm: true,
      });
    }
    return json({ error: updateError.message }, 400);
  }
  return json({ user: row });
});
