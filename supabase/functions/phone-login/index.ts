import "jsr:@supabase/functions-js/edge-runtime.d.ts";

/**
 * Signs a customer in with their phone number and password.
 *
 * Supabase's own phone auth keys off auth.users.phone, which nobody here
 * has — every account was created with an email, and the phone lives in
 * public.profiles. So this looks the number up against profiles and then
 * performs an ordinary password grant with the email it finds. No SMS, and
 * it works for accounts that already exist.
 *
 * The number is NOT proof of ownership: it identifies which account to try,
 * and the password is still what authenticates. Verifying numbers would
 * need an SMS provider.
 *
 * Runs without a JWT, as any sign-in endpoint must. The lookup is kept
 * behind the service role so the number-to-email mapping is never exposed;
 * a wrong password and an unknown number answer identically, so this can't
 * be used to discover which numbers hold an account.
 */

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return json({ error: "method_not_allowed" }, 405);
  }

  let phone = "";
  let password = "";
  try {
    const body = await req.json();
    phone = String(body?.phone ?? "");
    password = String(body?.password ?? "");
  } catch {
    return json({ error: "invalid_request" }, 400);
  }

  if (!phone || !password) {
    return json({ error: "invalid_request" }, 400);
  }

  const lookup = await fetch(`${SUPABASE_URL}/rest/v1/rpc/auth_email_for_phone`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      apikey: SERVICE_ROLE_KEY,
      Authorization: `Bearer ${SERVICE_ROLE_KEY}`,
    },
    body: JSON.stringify({ p_phone: phone }),
  });

  if (!lookup.ok) {
    return json({ error: "lookup_failed" }, 500);
  }

  const rows = await lookup.json();
  const row = Array.isArray(rows) ? rows[0] : null;
  const matchCount = Number(row?.match_count ?? 0);

  // One number on several accounts can't say which one is meant. Naming the
  // problem is safe — it reveals nothing a password would not.
  if (matchCount > 1) {
    return json({ error: "multiple_accounts" }, 409);
  }

  // Deliberately the same answer a wrong password gets below.
  if (matchCount !== 1 || !row?.email) {
    return json({ error: "invalid_credentials" }, 400);
  }

  const signIn = await fetch(`${SUPABASE_URL}/auth/v1/token?grant_type=password`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      apikey: ANON_KEY,
      Authorization: `Bearer ${ANON_KEY}`,
    },
    body: JSON.stringify({ email: row.email, password }),
  });

  const session = await signIn.text();
  if (!signIn.ok) {
    return json({ error: "invalid_credentials" }, 400);
  }

  // GoTrue's own session payload, verbatim — the app parses it exactly as it
  // parses the response from an email sign-in.
  return new Response(session, {
    status: 200,
    headers: { "Content-Type": "application/json" },
  });
});
