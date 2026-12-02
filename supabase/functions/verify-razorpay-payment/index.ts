import "jsr:@supabase/functions-js/edge-runtime.d.ts";

/**
 * Says whether a Razorpay callback is genuine, and remembers the ones that are.
 *
 * The app is told by the Checkout SDK that a payment succeeded, and the app
 * cannot be trusted about that — a rooted phone can call the success path
 * with anything it likes. Razorpay signs `order_id|payment_id` with the key
 * secret, and only a holder of that secret can recompute it. That is what
 * this function does.
 *
 * When the signature matches it also asks Razorpay what that order was for
 * and writes the payment to `verified_payments` (with the amount really
 * paid). The place_order database function only accepts a payment that is on
 * that list, for at least the amount due, and only once — so an order cannot
 * be marked paid by a phone that merely claims a payment id.
 *
 * Compared in constant time: a byte-at-a-time comparison that returns early
 * leaks, through timing, how much of a guessed signature was right.
 */

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const KEY_ID = Deno.env.get("RAZORPAY_KEY_ID") ?? "";
const KEY_SECRET = Deno.env.get("RAZORPAY_KEY_SECRET") ?? "";

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

async function currentUserId(authHeader: string | null): Promise<string | null> {
  if (!authHeader) return null;
  const response = await fetch(`${SUPABASE_URL}/auth/v1/user`, {
    headers: { apikey: ANON_KEY, Authorization: authHeader },
  });
  if (!response.ok) return null;
  const user = await response.json().catch(() => null);
  return user?.id ?? null;
}

function hex(buffer: ArrayBuffer): string {
  return Array.from(new Uint8Array(buffer))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function equalsInConstantTime(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "POST only" }, 405);
  if (!KEY_SECRET) return json({ valid: false, error: "Online payment is not configured yet" }, 503);
  const userId = await currentUserId(req.headers.get("Authorization"));
  if (!userId) {
    return json({ valid: false, error: "Sign in to pay online" }, 401);
  }

  let orderId = "";
  let paymentId = "";
  let signature = "";
  try {
    const body = await req.json();
    orderId = String(body?.order_id ?? "");
    paymentId = String(body?.payment_id ?? "");
    signature = String(body?.signature ?? "");
  } catch {
    return json({ valid: false, error: "Bad request" }, 400);
  }
  if (!orderId || !paymentId || !signature) {
    return json({ valid: false, error: "Bad request" }, 400);
  }

  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(KEY_SECRET),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const mac = await crypto.subtle.sign(
    "HMAC",
    key,
    new TextEncoder().encode(`${orderId}|${paymentId}`),
  );

  const valid = equalsInConstantTime(hex(mac), signature.toLowerCase());
  if (!valid) {
    console.error("razorpay signature mismatch for order", orderId);
    return json({ valid: false }, 200);
  }

  // The signature is good. Ask Razorpay what that order was for, so the
  // amount on record is the real one and not something the app said.
  const rz = await fetch(`https://api.razorpay.com/v1/orders/${encodeURIComponent(orderId)}`, {
    headers: { Authorization: `Basic ${btoa(`${KEY_ID}:${KEY_SECRET}`)}` },
  });
  const rzOrder = await rz.json().catch(() => null);
  const amountPaise = Number(rzOrder?.amount);
  if (!rz.ok || !Number.isFinite(amountPaise) || amountPaise <= 0) {
    console.error("could not read razorpay order", orderId, rz.status);
    return json({ valid: false, error: "Could not confirm the payment amount" }, 502);
  }

  if (!SERVICE_KEY) {
    console.error("SUPABASE_SERVICE_ROLE_KEY is not set");
    return json({ valid: false, error: "Payments cannot be recorded yet" }, 503);
  }
  const saved = await fetch(`${SUPABASE_URL}/rest/v1/verified_payments`, {
    method: "POST",
    headers: {
      apikey: SERVICE_KEY,
      Authorization: `Bearer ${SERVICE_KEY}`,
      "Content-Type": "application/json",
      // A payment id is recorded once; repeats leave the first record alone.
      Prefer: "resolution=ignore-duplicates,return=minimal",
    },
    body: JSON.stringify({
      payment_id: paymentId,
      razorpay_order_id: orderId,
      user_id: userId,
      amount_paise: Math.round(amountPaise),
    }),
  });
  if (!saved.ok) {
    console.error("could not record the payment", saved.status, await saved.text().catch(() => ""));
    return json({ valid: false, error: "Could not record the payment" }, 500);
  }

  return json({ valid: true }, 200);
});
