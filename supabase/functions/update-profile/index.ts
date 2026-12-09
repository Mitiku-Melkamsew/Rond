// POST /functions/v1/update-profile
// Body: { first_name, last_name, phone }
// Lets an authenticated active user update their own name and login phone number.
import {
  authEmail,
  corsHeaders,
  json,
  normalizePhone,
  requireAuthenticatedUser,
} from "../_shared/auth.ts";

const normalizeName = (raw: unknown): string =>
  typeof raw === "string" ? raw.trim().replace(/\s+/g, " ").toLowerCase() : "";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const gate = await requireAuthenticatedUser(req);
  if (gate instanceof Response) return gate;
  const { admin, appUserId, authUserId } = gate;

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return json({ error: "Invalid JSON" }, 400);
  }

  const firstName = normalizeName(body.first_name);
  const lastName = normalizeName(body.last_name);
  const name = [firstName, lastName].filter(Boolean).join(" ").trim();
  const phone = normalizePhone(body.phone);

  if (!firstName) return json({ error: "First name is required" }, 400);
  if (!phone) return json({ error: "Phone must be 6 to 15 digits" }, 400);

  const { data: conflict } = await admin
    .from("users")
    .select("id")
    .eq("phone", phone)
    .neq("id", appUserId)
    .maybeSingle();
  if (conflict) {
    return json({ error: "This number is used by another account." }, 409);
  }

  const { data: existing } = await admin
    .from("users")
    .select("phone")
    .eq("id", appUserId)
    .single();

  const phoneChanged = existing?.phone !== phone;
  if (phoneChanged) {
    const { error: authErr } = await admin.auth.admin.updateUserById(authUserId, {
      email: authEmail(phone),
      email_confirm: true,
    });
    if (authErr) {
      return json({ error: authErr.message }, 400);
    }
  }

  const { data: updated, error: updateErr } = await admin
    .from("users")
    .update({
      first_name: firstName,
      last_name: lastName,
      name,
      phone,
    })
    .eq("id", appUserId)
    .select()
    .single();

  if (updateErr) {
    if (phoneChanged && existing?.phone) {
      await admin.auth.admin.updateUserById(authUserId, {
        email: authEmail(existing.phone as string),
        email_confirm: true,
      });
    }
    return json({ error: updateErr.message }, 400);
  }

  return json({ user: updated }, 200);
});
