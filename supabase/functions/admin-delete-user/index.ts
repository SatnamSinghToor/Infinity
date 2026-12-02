import "jsr:@supabase/functions-js/edge-runtime.d.ts";

/**
 * Deletes an account outright, on an admin's say-so.
 *
 * Removing a row from auth.users cascades into profiles and from there into
 * orders, products, addresses and the rest — so this is not reversible and
 * not the everyday answer. Suspending (profiles.is_active = false) is.
 *
 * The service role key never leaves the server, so the deletion lives here
 * rather than in the app. The caller's own JWT is what decides whether they
 * are allowed to ask: their profile has to say admin. An admin cannot delete
 * themselves — that is how an app ends up with nobody who can administer it.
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

/** The account behind the caller's bearer token, or null if it isn't a valid session. */
async function callerId(authHeader: string | null): Promise<string | null> {
  if (!authHeader) return null;
  const response = await fetch(`${SUPABASE_URL}/auth/v1/user`, {
    headers: { apikey: ANON_KEY, Authorization: authHeader },
  });
  if (!response.ok) return null;
  const user = await response.json();
  return typeof user?.id === "string" ? user.id : null;
}

async function roleOf(userId: string): Promise<string | null> {
  const url = `${SUPABASE_URL}/rest/v1/profiles?id=eq.${userId}&select=role`;
  const response = await fetch(url, {
    headers: {
      apikey: SERVICE_ROLE_KEY,
      Authorization: `Bearer ${SERVICE_ROLE_KEY}`,
    },
  });
  if (!response.ok) return null;
  const rows = await response.json();
  return Array.isArray(rows) && rows[0] ? rows[0].role ?? null : null;
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const caller = await callerId(req.headers.get("Authorization"));
  if (!caller) return json({ error: "unauthenticated" }, 401);
  if ((await roleOf(caller)) !== "admin") return json({ error: "not_admin" }, 403);

  let targetId = "";
  try {
    const body = await req.json();
    targetId = String(body?.user_id ?? "");
  } catch {
    return json({ error: "invalid_request" }, 400);
  }
  if (!targetId) return json({ error: "invalid_request" }, 400);
  if (targetId === caller) return json({ error: "cannot_delete_self" }, 400);

  const response = await fetch(
    `${SUPABASE_URL}/auth/v1/admin/users/${targetId}`,
    {
      method: "DELETE",
      headers: {
        apikey: SERVICE_ROLE_KEY,
        Authorization: `Bearer ${SERVICE_ROLE_KEY}`,
      },
    },
  );

  if (response.ok) return json({ deleted: targetId }, 200);

  const detail = await response.text();

  // profiles.referred_by has no cascade, so an account that referred someone
  // cannot be removed until that link is cleared. Worth naming: the raw
  // constraint error tells an admin nothing about what to do next.
  if (/referred_by/.test(detail)) {
    return json({ error: "referred_by_others" }, 409);
  }

  return json({ error: "delete_failed", detail }, 500);
});
