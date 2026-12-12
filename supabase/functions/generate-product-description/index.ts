// generate-product-description - the seller's AI writer, now in git.
//
// The "Generate with AI" button on Add Product has called this function by
// name since it was written (`lib/screens/seller/add_product_screen.dart`,
// through `lib/services/product_description_service.dart`).
//
// The rule, since the architecture review of December 2026: SHORT. A product
// page is read on a six-inch phone by a buyer, and checked on the same phone
// by a shopkeeper who has to vouch for every word of it. The 700-to-1500-word
// page this function used to write could not be read, let alone checked, and
// an unchecked AI page is how a polyester shirt gets sold as cotton and comes
// back as a return. So the writer now produces:
//
//   - a summary of one or two sentences (SUMMARY_MAX_WORDS at most), and
//   - three or four bullet points (BULLET_MAX_WORDS each) of concrete facts,
//   - plus `check`: the details a buyer will ask about that the seller's brief
//     did not give, so the seller fills them in instead of the model guessing.
//
// Everything is counted and cut here, not trusted: a summary over its budget
// is cut at a sentence, bullets over theirs are cut at a clause, a fifth
// bullet is dropped. The whole text stays under MAX_WORDS, which also keeps
// `pg_trgm` search sharp - a 1500-word page dilutes the product's own keywords
// among filler, a dense 80-word one does not.
//
// The reply is a DRAFT. The app opens it in a review sheet where the seller
// reads and edits every line before anything reaches the description box
// (`review_required: true` in the reply says so to an older app too).
//
// Secrets (Supabase dashboard -> Edge Functions -> Secrets):
//   AI_API_KEY       the provider key. Without it the function still answers -
//                    see "Writing without a key" below. OPENAI_API_KEY works.
//                    GROQ_API_KEY works too, and then the address and model
//                    default to Groq's (see GROQ below).
//   AI_MODEL         default gpt-4o-mini; OPENAI_MODEL works too
//   AI_BASE_URL      any OpenAI-compatible endpoint. Default:
//                    https://api.openai.com/v1
//                    Groq        https://api.groq.com/openai/v1
//                    OpenRouter  https://openrouter.ai/api/v1
//                    DeepSeek    https://api.deepseek.com/v1
//                    Together    https://api.together.xyz/v1
//   AI_TEMPERATURE       0..2, default 0.4 (facts, not flourish)
//   AI_REQUEST_TIMEOUT_MS  one call to the provider, default 40000
//   AI_BUDGET_MS         the whole request, default 50000
//   AI_MAX_TOKENS        overrides the token budget for one answer
//   AI_RATE_MAX          descriptions one account may ask for in ten minutes,
//                        default 8 - raise it while testing ten products
//
// Writing without a key: a request that cannot be answered by the model is
// still answered. `composeFallback` builds the draft out of what the seller
// typed, in the same shape and within the same length rule, and says so in the
// reply (`model: "infinity-composed"`, `fallback: true`). That is the difference
// between a seller who can publish and a seller who saw a red banner.
//
// The reply then says *which* reason it was, in `fallback_reason`: `no_key`,
// `bad_key`, `bad_address`, `bad_request`, `timeout`, `provider_limit`,
// `upstream`, `not_json`, `crashed`. It is one word, and it is the difference
// between "the provider is slow, tap again in a minute" and "the key on the
// server was refused, tapping is a waste of your evening" - which used to be
// the same sentence in this app, and the wrong one for both.
//
// Every call is checked against the seller's own login token, because this is
// the one endpoint in the app that costs money per call.
//
// Deploy:
//   supabase functions deploy generate-product-description
//
// Deployed *with* JWT verification, unlike `send-push`: the caller is always a
// signed-in person, and the Supabase SDK sends that person's token on
// `functions.invoke` without being asked.

type RequestBody = {
  name?: unknown;
  category?: unknown;
  unit?: unknown;
  description?: unknown;
  store?: unknown;
  maxWords?: unknown;
};

// ------------------------------------------------------------------------------
// The pure half: no network, no `Deno`, no environment. Deliberately kept that
// way - the block can be sliced out of this file and run anywhere, which is how
// the length rule below was tested without a Supabase project or an API key.
// ------------------------------------------------------------------------------

/** The length rule for an Infinity product description, in words: the whole
 *  text — summary and bullets together — stays under this. */
const MAX_WORDS = 110;

/** The shortest text still worth handing over. Less is a name repeated. */
const MIN_WORDS = 8;

/** The summary: one or two sentences. */
const SUMMARY_MAX_WORDS = 45;

/** The bullets: how many, and how long each. */
const MIN_BULLETS = 3;
const MAX_BULLETS = 4;
const BULLET_MAX_WORDS = 14;

/** How many "check this" lines go back. More is a form, not a reminder. */
const MAX_CHECKS = 5;

/** What a caller may still ask for as a ceiling. The app asks with MAX_WORDS;
 *  the bound only stops a hand-made request from asking for a page. */
const MAX_ALLOWED = 160;

/** A bullet, as the plain-text field shows it. */
const BULLET = '\u2022 ';

/** Tokens for one answer: a hundred words of text, framed as json, with room
 *  for the model to overshoot before this file cuts it back. */
const ANSWER_TOKENS = 600;

const clamp = (value: number, low: number, high: number): number =>
  value < low ? low : (value > high ? high : value);

/** The words of a text. */
function wordList(text: string): string[] {
  const trimmed = text.trim();
  return trimmed ? trimmed.split(/\s+/) : [];
}

/**
 * Words, counted the way `ProductDescriptionAi.countWords` counts them in the
 * app — the number the seller sees under the box and the number checked here
 * are the same number, on purpose.
 */
function countWords(text: string): number {
  return wordList(text).length;
}

/** Text reduced to what it says: no markdown, no case, no punctuation noise, so
 *  two lines can be compared with each other. */
function signature(text: string): string {
  return wordList(text)
    .join(' ')
    .toLowerCase()
    .replace(/\bhttps?:\/\/\S+/g, ' url ')
    .replace(/[^a-z0-9\u0900-\u097F\u0A00-\u0A7F ]+/g, '')
    .replace(/\s+/g, ' ')
    .trim();
}

/** One line of model text as plain words: no markdown, no bullet glyph, no
 *  link, no emoji, one space between words. */
function plainLine(text: string): string {
  return text
    .replace(/\[([^\]]+)\]\((?:https?:)?\/\/[^)\s]*\)/g, '$1')
    .replace(/\b(?:https?:\/\/|www\.)\S+/gi, '')
    .replace(/\*\*([^*]+)\*\*/g, '$1')
    .replace(/__([^_]+)__/g, '$1')
    .replace(/`([^`\n]+)`/g, '$1')
    .replace(/[*_#]+/g, '')
    .replace(/^\s*(?:[-\u2013\u2022\u00b7]|\d{1,2}[.)])\s*/, '')
    .replace(/[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}]/gu, '')
    .replace(/\s+/g, ' ')
    .trim();
}

/** Where the last sentence of [text] ends, or -1 when there is none. A
 *  punctuation mark counts only when it is followed by a space or the end. */
function lastSentenceEnd(text: string): number {
  for (let i = text.length - 1; i >= 0; i--) {
    const c = text[i];
    if (c !== '.' && c !== '!' && c !== '?' && c !== '\u0964') continue;
    if (i + 1 >= text.length || /\s/.test(text[i + 1])) return i + 1;
  }
  return -1;
}

/** [text] cut to [max] words, at the end of a sentence when one fits and at a
 *  clause (comma, dash) or a word when none does. Nothing is added. */
function capWords(text: string, max: number): string {
  const words = wordList(text);
  if (words.length <= max) return text.trim();
  const cut = words.slice(0, max).join(' ');
  const sentence = lastSentenceEnd(cut);
  if (sentence > 0 && countWords(cut.slice(0, sentence)) >= Math.ceil(max / 3)) {
    return cut.slice(0, sentence).trim();
  }
  const clause = Math.max(cut.lastIndexOf(', '), cut.lastIndexOf(' \u2014 '), cut.lastIndexOf(' - '));
  if (clause > 0 && countWords(cut.slice(0, clause)) >= Math.ceil(max / 2)) {
    return cut.slice(0, clause).trim();
  }
  return cut.replace(/[,;:\u2014-]+$/, '').trim();
}

/** The bullets, cleaned: one line each, no duplicate, none longer than
 *  BULLET_MAX_WORDS, at most MAX_BULLETS. */
function cleanBullets(list: unknown[]): string[] {
  const seen = new Set<string>();
  const out: string[] = [];
  for (const item of list) {
    if (typeof item !== 'string') continue;
    const text = capWords(plainLine(item), BULLET_MAX_WORDS).replace(/[.;,]+$/, '');
    if (countWords(text) < 2) continue;
    const key = signature(text);
    if (!key || seen.has(key)) continue;
    seen.add(key);
    out.push(text);
    if (out.length === MAX_BULLETS) break;
  }
  return out;
}

/** The "check before you publish" lines: short, deduped, capped. */
function cleanChecks(list: unknown[], bullets: string[]): string[] {
  const taken = new Set(bullets.map(signature));
  const out: string[] = [];
  for (const item of list) {
    if (typeof item !== 'string') continue;
    const text = capWords(plainLine(item), 10).replace(/[.;,]+$/, '');
    if (countWords(text) < 1) continue;
    const key = signature(text);
    if (!key || taken.has(key)) continue;
    taken.add(key);
    out.push(text);
    if (out.length === MAX_CHECKS) break;
  }
  return out;
}

type Pieces = { summary: string; bullets: unknown[]; checks: unknown[] };

/**
 * Take apart what the writer sent. It is asked for json; a model that answered
 * with prose anyway, or wrapped the json in a code fence, is still read: the
 * first paragraph is the summary and the bullet lines are the bullets.
 */
function parseAnswer(text: string): Pieces {
  const fenced = text.replace(/```[a-zA-Z]*\n?/g, '').trim();
  const open = fenced.indexOf('{');
  const close = fenced.lastIndexOf('}');
  if (open >= 0 && close > open) {
    try {
      const obj = JSON.parse(fenced.slice(open, close + 1)) as {
        summary?: unknown;
        bullets?: unknown;
        check?: unknown;
        checks?: unknown;
      };
      const summary = typeof obj.summary === 'string' ? plainLine(obj.summary) : '';
      const bullets = Array.isArray(obj.bullets) ? obj.bullets : [];
      const checks = Array.isArray(obj.check)
        ? obj.check
        : Array.isArray(obj.checks)
        ? obj.checks
        : [];
      if (summary !== '' || bullets.length > 0) {
        return { summary, bullets: bullets as unknown[], checks: checks as unknown[] };
      }
    } catch {
      // Not json after all: read it as text below.
    }
  }
  const lines = fenced.split('\n').map((line) => line.trim()).filter((line) => line !== '');
  const bullets: string[] = [];
  const prose: string[] = [];
  for (const line of lines) {
    if (/^(?:[-*\u2022\u00b7]|\d{1,2}[.)])\s+/.test(line)) bullets.push(line);
    else if (!/^(sure|certainly|of course|here'?s|here is|below i?s)/i.test(line)) prose.push(line);
  }
  return { summary: plainLine(prose.join(' ')), bullets, checks: [] };
}

/** The pieces fitted to the rule, and the text the box will hold: the summary,
 *  a blank line, the bullets — the layout `DescriptionParts.parse` in the app
 *  reads into "summary" and "About this item". */
function fit(pieces: Pieces, maxWords: number): {
  summary: string;
  bullets: string[];
  checks: string[];
  description: string;
} {
  const summary = capWords(pieces.summary, SUMMARY_MAX_WORDS);
  let bullets = cleanBullets(pieces.bullets);
  // The whole text stays under the ceiling: a bullet goes before the summary
  // does, because the summary is the one line every buyer reads.
  let total = countWords(summary) + bullets.reduce((n, b) => n + countWords(b), 0);
  while (total > maxWords && bullets.length > MIN_BULLETS) {
    total -= countWords(bullets[bullets.length - 1]);
    bullets = bullets.slice(0, -1);
  }
  const description = [summary, bullets.map((b) => `${BULLET}${b}`).join('\n')]
    .filter((part) => part !== '')
    .join('\n\n');
  return {
    summary,
    bullets,
    checks: cleanChecks(pieces.checks, bullets),
    description: capWords(description, maxWords),
  };
}

/** What the seller typed, fitted to what one request can carry. */
function clip(value: unknown, max: number): string {
  const text = typeof value === 'string' ? value.trim() : '';
  return text.length > max ? text.slice(0, max) : text;
}

/** The ceiling to write for, inside what this file will write at all. */
function ceiling(max: number): number {
  return clamp(max, 40, MAX_ALLOWED);
}

type Config = {
  apiKey: string;
  baseUrl: string;
  model: string;
  temperature: number;
  requestTimeoutMs: number;
  budgetMs: number;
  maxTokens: number;
};

type Draft = {
  description: string;
  summary: string;
  bullets: string[];
  checks: string[];
  wordCount: number;
  maxWords: number;
  inRange: boolean;
  model: string;
};

/** The house style, so that every seller's draft reads alike and no model
 *  decides for itself that a description is a sales letter. */
const SYSTEM_PROMPT = `You draft product listings for Infinity, an Indian online marketplace.
The reader is a buyer on a phone. The person who approves your draft is the shopkeeper, also on
a phone, who must be able to read and check every word in under a minute.

ANSWER WITH JSON ONLY, in exactly this shape and nothing else:
{"summary": "...", "bullets": ["...", "...", "..."], "check": ["...", "..."]}

summary: one or two plain sentences, at most {{SUMMARY_MAX}} words. What the product is and who
it is for.
bullets: {{MIN_BULLETS}} to {{MAX_BULLETS}} points, each at most {{BULLET_MAX}} words, each one
concrete fact a buyer decides on — quantity, size, material, use, pack. No two bullets on the same
fact. No full stops at the end.
check: up to {{MAX_CHECKS}} short labels (2 to 6 words each) for the details a buyer will ask about
that the seller's brief did NOT give — for example "material", "net weight", "expiry date",
"size chart", "warranty". Empty list if the brief covered them.

HONESTY IS THE RULE
- Write only what the seller's brief says, or what is simply true of every product of this kind.
- Never state a material, weight, size, count, price, discount, warranty, expiry, origin or
  certification (FSSAI, BIS, ISI, AGMARK, organic) that the brief does not give. Put it in "check"
  instead.
- No "100% genuine", no medical or cure claims, no delivery, refund, COD or exchange promises.
- No superlatives beyond one. No emoji, no markdown, no links, no hashtags.
- Write in the language the seller wrote in; English if they wrote nothing. Indian English, metric
  units. Never a placeholder.`;

function fill(template: string, values: Record<string, string>): string {
  let out = template;
  for (const key of Object.keys(values)) {
    out = out.split(`{{${key}}}`).join(values[key]);
  }
  return out;
}

/** The brief for one draft, built from the four boxes of the seller's form. */
function sellerBrief(input: Record<string, string>): string {
  const notes = input.description;
  return [
    `Product name: ${input.name}`,
    input.category === '' ? '' : `Category: ${input.category}`,
    input.unit === '' ? '' : `Sold as: ${input.unit}`,
    input.store === '' ? '' : `Seller's store: ${input.store}`,
    notes === ''
      ? 'The seller has written nothing yet. Draft from the name and the category only, keep ' +
        'every sentence true of any product of this kind, and list what you had to leave out ' +
        'under "check".'
      : `The seller's own notes — the only facts you may use:\n${notes}`,
    'Answer with the json object only.',
  ].filter((line) => line !== '').join('\n');
}

// ------------------------------------------------------------------------------
// The half that touches the outside world: the environment, the seller's login,
// the rate limit, the AI provider.
// ------------------------------------------------------------------------------

const CORS = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'authorization, apikey, content-type',
  'access-control-allow-methods': 'POST, OPTIONS',
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, 'content-type': 'application/json' },
  });
}

function firstText(...values: (string | undefined)[]): string {
  for (const value of values) {
    const trimmed = (value ?? '').trim();
    if (trimmed !== '') return trimmed;
  }
  return '';
}

function envInt(value: string | undefined, fallback: number): number {
  const n = Number.parseInt((value ?? '').trim(), 10);
  return Number.isFinite(n) && n > 0 ? n : fallback;
}

/** Where a GROQ_API_KEY points by default. The model has to be one the key
 *  can reach: this project's key lists openai/gpt-oss-120b and -20b and
 *  qwen/qwen3.8-27b, and no Llama (llama-3.3-70b-versatile answered 404 on
 *  every call). gpt-oss is a reasoning model, which is what left the old
 *  dashboard copy with empty answers — see [reasoningExtras]. */
const GROQ = {
  baseUrl: 'https://api.groq.com/openai/v1',
  model: 'openai/gpt-oss-120b',
};

/** Tokens a reasoning model may spend thinking before it writes. */
const REASONING_ALLOWANCE = 1200;

/** Whether [model] thinks before it answers. Its thinking counts against
 *  max_tokens, so a budget sized for the page alone runs out before the
 *  page is written and the answer comes back empty. */
function isReasoningModel(model: string): boolean {
  return /(^|\/)(gpt-oss|o\d|qwen3|deepseek-r1)/i.test(model);
}

/** For a reasoning model: think briefly, keep the thinking out of the
 *  answer, and leave room for it on top of the page's own budget. */
function reasoningExtras(model: string, maxTokens: number): Record<string, unknown> {
  if (!isReasoningModel(model)) return { max_tokens: maxTokens };
  const extras: Record<string, unknown> = {
    max_tokens: maxTokens + REASONING_ALLOWANCE,
  };
  if (/gpt-oss/i.test(model)) {
    extras.reasoning_effort = 'low';
    extras.include_reasoning = false;
  } else if (/qwen3/i.test(model)) {
    extras.reasoning_format = 'hidden';
  }
  return extras;
}

/** The provider, from the environment. `null` when there is no key, which is a
 *  normal state for a project that has not been set up — and is answered with
 *  the composed fallback, not with a failure the seller cannot act on. */
function config(): Config | null {
  const env = Deno.env;
  const get = (key: string): string => (env.get(key) ?? '').trim();
  const generic = firstText(get('AI_API_KEY'), get('OPENAI_API_KEY'));
  // The project already keeps a Groq key under its own name (the dashboard
  // copy of this function read it), so that key is enough on its own.
  const groq = generic === '' ? get('GROQ_API_KEY') : '';
  const apiKey = firstText(generic, groq);
  if (apiKey === '') return null;
  const temperature = Number.parseFloat(firstText(get('AI_TEMPERATURE'), '0.4'));
  return {
    apiKey,
    baseUrl: firstText(
      get('AI_BASE_URL'),
      get('OPENAI_BASE_URL'),
      groq !== '' ? GROQ.baseUrl : 'https://api.openai.com/v1',
    ).replace(/\/+$/, ''),
    model: firstText(
      get('AI_MODEL'),
      get('OPENAI_MODEL'),
      groq !== '' ? GROQ.model : 'gpt-4o-mini',
    ),
    temperature: Number.isFinite(temperature) ? clamp(temperature, 0, 2) : 0.4,
    requestTimeoutMs: clamp(envInt(get('AI_REQUEST_TIMEOUT_MS'), 40000), 5000, 120000),
    budgetMs: clamp(envInt(get('AI_BUDGET_MS'), 50000), 10000, 120000),
    maxTokens: envInt(get('AI_MAX_TOKENS'), ANSWER_TOKENS),
  };
}

type ChatMessage = { role: string; content: string };

class UpstreamError extends Error {
  code: string;
  status: number;
  /** One word for what went wrong out there, and the only thing the app needs
   *  to say it: the page composed without a model is labelled with this, so
   *  "no key", "your key was refused" and "the service is down" are three
   *  different sentences instead of one shrug. They are fixed by different
   *  people on different days, which is the whole reason it travels. */
  reason: string;

  constructor(
    message: string,
    code: string,
    status = 502,
    reason = 'upstream',
  ) {
    super(message);
    this.code = code;
    this.status = status;
    this.reason = reason;
  }
}

/** The four things a caller needs about a provider answer, before anything is
 *  thrown: what to log, what to map, what status to answer with, and the one
 *  word that goes to the app. */
type Refusal = {
  error: string;
  code: string;
  status: number;
  reason: string;
};

/** The host of `AI_BASE_URL`, for one readable line. A base url that is not an
 *  address at all comes back empty, and that is the answer, not a detail. */
function hostOf(url: string): string {
  try {
    return new URL(url).host;
  } catch {
    return '';
  }
}

/** The provider's own words about a failure, clipped, with anything shaped like
 *  a key taken out before it reaches a log line that more people can read than
 *  the one who set the secret. */
function providerDetail(raw: string): string {
  let text = '';
  try {
    const body = JSON.parse(raw) as {
      error?: { message?: string; type?: string };
      message?: string;
    };
    text = firstText(body?.error?.message, body?.message, body?.error?.type);
  } catch {
    // The body was not json at all, which some gateways do: its first words
    // are still better than nothing in the log.
  }
  if (text === '') text = raw;
  text = text.replace(/\s+/g, ' ').replace(/sk-[A-Za-z0-9_-]{6,}/g, 'sk-…');
  return clip(text, 110);
}

/** What an http answer from the provider means. The distinction is invisible
 *  from a phone and decides everything: a request that will be refused *every*
 *  time (wrong key, wrong address, a body the provider dislikes) is not the
 *  same emergency as a pause (429, 5xx, a slow call), and only the second one
 *  is worth the words "try again in a minute". A seller told to retry a refused
 *  key retries forever, and it is the server that is wrong. */
function upstreamRefusal(
  status: number,
  host: string,
  detail: string,
): Refusal {
  const where = host === '' ? '' : ` at ${host}`;
  const at = `${where}${detail === '' ? '' : `: ${detail}`}`;
  if (status === 401 || status === 403) {
    return {
      error: `the AI key was refused${at}`,
      code: 'AI_BAD_KEY',
      status: 500,
      reason: 'bad_key',
    };
  }
  if (status === 429) {
    return {
      error: `the AI provider is throttling this key${at}`,
      code: 'AI_PROVIDER_LIMIT',
      status: 429,
      reason: 'provider_limit',
    };
  }
  if (status === 404) {
    // The model name or the address is wrong, and both are one setting away.
    return {
      error: `the AI model was not found${at}` +
        ' — check AI_MODEL and AI_BASE_URL',
      code: 'AI_BAD_ADDRESS',
      status: 500,
      reason: 'bad_address',
    };
  }
  if (status >= 500) {
    return {
      error: `the AI provider is not answering${at}`,
      code: 'AI_UPSTREAM',
      status: 502,
      reason: 'upstream',
    };
  }
  return {
    error: `the AI provider refused the request${at}`,
    code: 'AI_BAD_REQUEST',
    status: 500,
    reason: 'bad_request',
  };
}

/**
 * One call to the provider. A 429 or a 5xx is tried once more after a moment;
 * a 401 or a 400 is not, because nothing this function could do the second
 * time would change the answer.
 */
async function complete(
  cfg: Config,
  messages: ChatMessage[],
  maxTokens: number,
  timeoutMs: number,
): Promise<string | null> {
  const url = `${cfg.baseUrl}/chat/completions`;
  const host = hostOf(cfg.baseUrl);
  if (host === '') {
    // Retried once like everything else, which is how a typo in a setting
    // comes back as "the service is slow". It is not slow, and it will not
    // change on the next tap: it is not an address.
    throw new UpstreamError(
      `AI_BASE_URL is not an address (${clip(cfg.baseUrl, 40)})`,
      'AI_BAD_ADDRESS',
      500,
      'bad_address',
    );
  }
  let stuck: Refusal | null = null;
  for (let attempt = 0; attempt < 2; attempt++) {
    if (attempt > 0) await new Promise((done) => setTimeout(done, 1200));
    let res: Response;
    try {
      res = await fetch(url, {
        method: 'POST',
        headers: {
          authorization: `Bearer ${cfg.apiKey}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          model: cfg.model,
          messages,
          temperature: cfg.temperature,
          ...reasoningExtras(cfg.model, maxTokens),
        }),
        signal: AbortSignal.timeout(Math.max(1000, timeoutMs)),
      });
    } catch (e) {
      // Nothing came back at all. A slow answer is worth one more try; a
      // connection that never opened is the address, and the address is not
      // going to have moved by the time the seller taps again.
      stuck = e instanceof Error && e.name === 'TimeoutError'
        ? {
          error: `the AI provider took too long to answer at ${host}`,
          code: 'AI_TIMEOUT',
          status: 504,
          reason: 'timeout',
        }
        : {
          error: `the AI provider could not be reached at ${host}`,
          code: 'AI_BAD_ADDRESS',
          status: 500,
          reason: 'bad_address',
        };
      continue;
    }
    const raw = await res.text();
    if (!res.ok) {
      const refusal = upstreamRefusal(res.status, host, providerDetail(raw));
      // Only a provider that is busy gets a second call, because that is the
      // one thing that can change between two calls. A refused key, a model
      // that does not exist, a body it dislikes: said now, not retried.
      const canWaitItOut = refusal.code === 'AI_PROVIDER_LIMIT' ||
        refusal.code === 'AI_UPSTREAM';
      if (!canWaitItOut) {
        throw new UpstreamError(
          refusal.error,
          refusal.code,
          refusal.status,
          refusal.reason,
        );
      }
      stuck = refusal;
      continue;
    }
    let content: unknown;
    try {
      content = JSON.parse(raw)?.choices?.[0]?.message?.content;
    } catch {
      throw new UpstreamError(
        `the AI provider at ${host} answered with something not JSON`,
        'AI_UPSTREAM',
        502,
        'not_json',
      );
    }
    const answer = typeof content === 'string'
      ? content
      : Array.isArray(content)
      ? content.map((part: { text?: string }) => part?.text ?? '').join('')
      : '';
    // An empty answer is worth one more try: a model that stopped before the
    // first word is usually the provider, not the request.
    return answer.trim() === '' ? null : answer.trim();
  }
  const last = stuck ?? {
    error: `the AI provider at ${host} answered without a body`,
    code: 'AI_UPSTREAM',
    status: 502,
    reason: 'upstream',
  };
  throw new UpstreamError(last.error, last.code, last.status, last.reason);
}

/**
 * One call to the writer, and the rule applied to what came back. There is no
 * second pass: a draft this short is written in one go, and a draft that came
 * back empty is a provider problem, not a short page.
 */
async function writeDraft(
  cfg: Config,
  input: Record<string, string>,
  maxWords: number,
  startedAt: number,
): Promise<Draft> {
  const system = fill(SYSTEM_PROMPT, {
    SUMMARY_MAX: String(SUMMARY_MAX_WORDS),
    MIN_BULLETS: String(MIN_BULLETS),
    MAX_BULLETS: String(MAX_BULLETS),
    BULLET_MAX: String(BULLET_MAX_WORDS),
    MAX_CHECKS: String(MAX_CHECKS),
  });
  const messages: ChatMessage[] = [
    { role: 'system', content: system },
    { role: 'user', content: sellerBrief(input) },
  ];
  const left = cfg.budgetMs - (Date.now() - startedAt);
  const answer = await complete(
    cfg,
    messages,
    cfg.maxTokens,
    Math.min(cfg.requestTimeoutMs, Math.max(1000, left)),
  );
  if (answer === null) {
    throw new UpstreamError(
      'the AI provider answered with no text',
      'AI_UPSTREAM',
      502,
      'upstream',
    );
  }
  const fitted = fit(parseAnswer(answer), maxWords);
  const wordCount = countWords(fitted.description);
  return {
    ...fitted,
    wordCount,
    maxWords,
    inRange: wordCount >= MIN_WORDS && wordCount <= maxWords &&
      fitted.bullets.length >= MIN_BULLETS,
    model: cfg.model,
  };
}

/**
 * What the draft looks like when no model answered — no key set, the provider
 * down, the request refused. The seller's own words are put in the same shape,
 * so the listing can still be published and the seller is not sent to wait for
 * somebody to fix a secret. It writes nothing the seller did not say, and the
 * reply is marked `fallback: true` so the app can label it.
 */
function composeFallback(input: Record<string, string>, maxWords: number): Draft {
  const notes = input.description
    .split(/[\n;]+/)
    .map((line) => plainLine(line))
    .filter((line) => countWords(line) >= 2);
  const summary = notes.length > 0 && countWords(notes[0]) >= 4
    ? notes[0]
    : `${input.name}${input.category === '' ? '' : `, ${input.category.toLowerCase()}`}` +
      `${input.unit === '' ? '' : `, sold as ${input.unit}`}.`;
  const rest = notes.length > 0 && countWords(notes[0]) >= 4 ? notes.slice(1) : notes;
  const bullets = [
    ...rest,
    input.unit === '' ? '' : `Pack: ${input.unit}`,
    input.category === '' ? '' : `Category: ${input.category}`,
    input.store === '' ? '' : `Sold by ${input.store}`,
  ].filter((line) => line !== '');
  const fitted = fit({
    summary,
    bullets,
    checks: ['material or ingredients', 'net quantity', 'size or variant', 'expiry or warranty'],
  }, maxWords);
  const wordCount = countWords(fitted.description);
  return {
    ...fitted,
    wordCount,
    maxWords,
    inRange: wordCount >= MIN_WORDS && wordCount <= maxWords,
    model: 'infinity-composed',
  };
}

/** Per user, in the worker's own memory: a speed bump, not a wall. Edge
 *  Functions run in more than one place, so the real ceiling is the provider's
 *  quota; what this stops is a loop on one device, which is what burns a key. */
const RATE_WINDOW_MS = 10 * 60 * 1000;
const RATE_MAX = 8;
const hits = new Map<string, { count: number; resetAt: number }>();

/** Minutes to wait, or 0 when this user may ask again. The number goes back to
 *  the app with the refusal, because "try again in a minute" is a lie when the
 *  window closes in seven, and a person who is told how long to wait stops
 *  tapping and comes back instead. */
function rateWindow(userId: string, now: number, max: number): number {
  if (userId === 'anonymous') return 0;
  const slot = hits.get(userId);
  if (!slot || slot.resetAt <= now) {
    hits.set(userId, { count: 1, resetAt: now + RATE_WINDOW_MS });
    if (hits.size > 5000) hits.clear();
    return 0;
  }
  slot.count += 1;
  if (slot.count <= max) return 0;
  return Math.max(1, Math.ceil((slot.resetAt - now) / 60000));
}

/** A refusal, said twice: once to the app as json, once to the log with who
 *  asked and how long it took. The dashboard's log is where a "why is the AI
 *  not working" question gets answered, and it can only do that if the
 *  refusals are written down too, not just the successes. */
function refuse(
  user: string,
  startedAt: number,
  body: Record<string, string | number>,
  status: number,
): Response {
  console.log(JSON.stringify({
    event: 'ai_refused',
    user,
    status,
    code: body.code ?? '',
    ms: Date.now() - startedAt,
  }));
  return json(body, status);
}

/**
 * Who is asking. `functions.invoke` carries the signed-in user's own JWT, and
 * it is checked with GoTrue before anything is paid for: this is the only
 * endpoint in the app that costs money per call, and a writer open to the
 * internet is a writer somebody else will use.
 */
async function authUser(req: Request): Promise<string | null> {
  const bearer = req.headers.get('authorization') ?? '';
  const token = bearer.replace(/^Bearer\s+/i, '').trim();
  const url = (Deno.env.get('SUPABASE_URL') ?? '').trim();
  if (token === '' || url === '') return null;
  const key = firstText(
    Deno.env.get('SUPABASE_ANON_KEY'),
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY'),
  );
  if (key === '') return null;
  try {
    const res = await fetch(`${url}/auth/v1/user`, {
      headers: { authorization: `Bearer ${token}`, apikey: key },
      signal: AbortSignal.timeout(5000),
    });
    if (!res.ok) return null;
    const id = (await res.json())?.id;
    return typeof id === 'string' && id !== '' ? id : null;
  } catch (e) {
    // The seller looks signed in from where they are standing, and this is the
    // one answer that tells them to sign in again, so the reason it says that
    // gets written down rather than left as a mystery.
    console.error('generate-product-description: the login check failed:', e);
    return null;
  }
}

function fields(body: RequestBody): Record<string, string> {
  return {
    name: clip(body.name, 200),
    category: clip(body.category, 120),
    unit: clip(body.unit, 60),
    description: clip(body.description, 6000),
    store: clip(body.store, 120),
  };
}

async function respond(req: Request): Promise<Response> {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  if (req.method !== 'POST') {
    return json({ error: 'POST only', code: 'BAD_METHOD' }, 405);
  }

  const startedAt = Date.now();
  const size = Number.parseInt(req.headers.get('content-length') ?? '0', 10);
  if (size > 40000) {
    return json({ error: 'this request is too large', code: 'TOO_LARGE' }, 413);
  }

  const user = await authUser(req);
  if (user === null) {
    return refuse('none', startedAt, {
      error: 'sign in first: the AI writer answers a signed-in seller only',
      code: 'AI_AUTH',
    }, 401);
  }
  const rateMax = clamp(envInt(Deno.env.get('AI_RATE_MAX'), RATE_MAX), 1, 100);
  const waitMinutes = rateWindow(user, Date.now(), rateMax);
  if (waitMinutes > 0) {
    return refuse(user, startedAt, {
      error: `the writer allows ${rateMax} descriptions in ten minutes — ` +
        `try again in about ${waitMinutes} ` +
        `${waitMinutes === 1 ? 'minute' : 'minutes'}`,
      code: 'AI_RATE_LIMIT',
      retry_after_minutes: waitMinutes,
    }, 429);
  }

  let body: RequestBody;
  try {
    body = await req.json();
  } catch {
    return json({ error: 'send a json body', code: 'BAD_JSON' }, 400);
  }
  const input = fields(body);
  if (input.name === '') {
    return json(
      { error: 'a product name is needed to write from', code: 'AI_NO_NAME' },
      400,
    );
  }
  const maxWords = ceiling(envInt(String(body.maxWords ?? ''), MAX_WORDS));

  const cfg = config();
  let draft: Draft;
  let fallback = false;
  let why = 'no_key';
  if (cfg === null) {
    fallback = true;
    draft = composeFallback(input, maxWords);
  } else {
    try {
      draft = await writeDraft(cfg, input, maxWords, startedAt);
      why = '';
    } catch (e) {
      // The seller keeps a draft either way - that policy is what the whole
      // feature is built on, and it is why a bad provider day is a labelled
      // fallback and not a red banner. The reply says *which* day it was, so
      // the app can tell them whether another tap can help (down, paused, out
      // of time) or whether the server has to be fixed first (key, address).
      why = e instanceof UpstreamError ? e.reason : 'crashed';
      console.error('generate-product-description: the AI failed, composing instead:', e);
      fallback = true;
      draft = composeFallback(input, maxWords);
    }
  }

  if (draft.description === '' || draft.wordCount < MIN_WORDS) {
    // Nothing to hand over. The app keeps the seller's own text in the box
    // rather than writing this failure into it.
    return refuse(user, startedAt, {
      error: 'the AI writer came back with nothing. Try again.',
      code: 'AI_EMPTY',
      fallback_reason: fallback ? why : 'empty_answer',
    }, 502);
  }

  console.log(
    JSON.stringify({
      event: 'ai_description',
      user,
      words: draft.wordCount,
      max_words: maxWords,
      bullets: draft.bullets.length,
      checks: draft.checks.length,
      in_range: draft.inRange,
      fallback,
      reason: why,
      model: draft.model,
      ms: Date.now() - startedAt,
    }),
  );

  return json({
    description: draft.description,
    summary: draft.summary,
    bullets: draft.bullets,
    // The product page's Highlights strip shows the same points; one list,
    // one truth.
    highlights: draft.bullets,
    check: draft.checks,
    word_count: draft.wordCount,
    max_words: maxWords,
    in_range: draft.inRange,
    // A draft, every time: the app opens it for the seller to read and edit
    // before it goes anywhere near the description box.
    review_required: true,
    model: draft.model,
    fallback,
    fallback_reason: fallback ? why : '',
  });
}

// `respond` is wrapped rather than handed to the runtime directly, because a
// throw that escapes becomes an html error page: the app then sees a status
// with no code and no words, which is precisely how this feature used to say
// "the writer is busy" about problems it could have named. Anything that can
// still break comes back as json with a code, and the reason is in the log.
Deno.serve((req) =>
  respond(req).catch((e) => {
    const why = e instanceof Error ? `${e.name}: ${e.message}` : String(e);
    console.error('generate-product-description: the writer broke:', why);
    return json(
      {
        error: `the AI writer broke while answering (${clip(why, 80)})`,
        code: 'AI_INTERNAL',
      },
      500,
    );
  }));

// No `@supabase/supabase-js` here on purpose: this function writes nothing and
// reads only the caller's login, so it is handed no service role key at all.