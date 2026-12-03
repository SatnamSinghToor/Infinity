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
 * a wrong password and an unknown number answer identically — same body,
 * and the same GoTrue round-trip, so neither the reply nor the time it took
 * says whether a number holds an account.
 *
 * Attempts are rate-limited per number and per client IP through
 * public.login_rate_hit (migration 20261203100200). GoTrue's own limiter
 * cannot see individual callers behind this function.
 */

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

// Attempts allowed per window, per number and per client IP.
const PHONE_LIMIT = 8;
const IP_LIMIT = 40;
const WINDOW_SECONDS = 15 * 60;

function json(body: unknown, status: number, extra: Record<string, string> = {}): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json", ...extra },
  });
}

async function sha256Hex(text: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return Array.from(new Uint8Array(digest)).map((b) => b.toString(16).padStart(2, "0")).join("");
}

/** True when `key` has been seen more than `limit` times in the window. Fails open on error: a broken limiter must not lock everyone out. */
async function overLimit(key: string, limit: number): Promise<boolean> {
  try {
    const res = await fetch(`${SUPABASE_URL}/rest/v1/rpc/login_rate_hit`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        apikey: SERVICE_ROLE_KEY,
        Authorization: `Bearer ${SERVICE_ROLE_KEY}`,
      },
      body: JSON.stringify({ p_key: key, p_limit: limit, p_window_seconds: WINDOW_SECONDS }),
    });
    if (!res.ok) return false;
    return (await res.json()) === true;
  } catch {
    return false;
  }
}

function clientIp(req: Request): string {
  const forwarded = req.headers.get("x-forwarded-for") ?? "";
  return forwarded.split(",")[0].trim() || req.headers.get("cf-connecting-ip") || "unknown";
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

  const digits = phone.replace(/\D/g, "").slice(-10);
  const ip = clientIp(req);
  const [phoneBlocked, ipBlocked] = await Promise.all([
    overLimit(`phone:${await sha256Hex(digits)}`, PHONE_LIMIT),
    overLimit(`ip:${await sha256Hex(ip)}`, IP_LIMIT),
  ]);
  if (phoneBlocked || ipBlocked) {
    return json({ error: "too_many_attempts" }, 429, { "Retry-After": String(WINDOW_SECONDS) });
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

  // An unknown number still makes the GoTrue round-trip, against an address
  // that cannot exist, so that it takes as long as a wrong password does.
  // The answer is the same either way.
  const known = matchCount === 1 && Boolean(row?.email);
  const email = known ? String(row.email) : `no-account-${crypto.randomUUID()}@invalid.local`;

  const signIn = await fetch(`${SUPABASE_URL}/auth/v1/token?grant_type=password`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      apikey: ANON_KEY,
      Authorization: `Bearer ${ANON_KEY}`,
      // Let GoTrue's own per-IP limiter see the real caller too.
      "X-Forwarded-For": ip,
    },
    body: JSON.stringify({ email, password }),
  });

  const session = await signIn.text();
  if (!known || !signIn.ok) {
    return json({ error: "invalid_credentials" }, 400);
  }

  // GoTrue's own session payload, verbatim — the app parses it exactly as it
  // parses the response from an email sign-in.
  return new Response(session, {
    status: 200,
    headers: { "Content-Type": "application/json" },
  });
});
