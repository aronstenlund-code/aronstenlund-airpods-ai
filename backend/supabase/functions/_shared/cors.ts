import { english, userLang } from "./i18n.ts";
import { currentTest, jwtClaims, runWithTest, testMode, testTag, withTestMode } from "./testmode.ts";

/**
 * D62: browsers may call the functions from the GitHub Pages demo and from localhost (for development) only.
 * Native apps send no Origin header and are unaffected. Extra origins go in the secret/env `CORS_ORIGINS` (comma
 * separated, exact origins such as `https://earmind-xxx.vercel.app`, never a pattern): D202 moves the demo page and
 * the waitlist to Vercel (https://earmind.vercel.app, in DEFAULT_ORIGINS since it is public, K80); GitHub Pages stays
 * allowed until Vercel is live. The functions' own responses carry `*`; this wrapper
 * replaces it with the caller's origin when allowed and removes it otherwise (the browser then blocks).
 */
// K80 (D202): the demo page and waitlist on Vercel. A public address, so it is in code next to GitHub Pages (which
// stays until Vercel is verified); other or private origins still go in the CORS_ORIGINS secret.
export const DEFAULT_ORIGINS = ["https://aronstenlund-code.github.io", "https://earmind.vercel.app"];
const LOCAL = /^https?:\/\/(?:localhost|127\.0\.0\.1|\[::1\])(?::\d{1,5})?$/;
/** K114 (D249): the earmind project's own Vercel previews (team aron-cfdc): earmind-<hash>-aron-cfdc.vercel.app and
 *  earmind-git-<branch>-aron-cfdc.vercel.app. Another team's project can never end in -aron-cfdc.vercel.app. */
const PREVIEW = /^https:\/\/earmind-[a-z0-9]+(?:-[a-z0-9]+)*-aron-cfdc\.vercel\.app$/;

export function originAllowed(origin: string, extra: string[] = []): boolean {
  return DEFAULT_ORIGINS.includes(origin) || extra.includes(origin) || LOCAL.test(origin) || PREVIEW.test(origin);
}

export function extraOriginsFromEnv(
  env: { get(k: string): string | undefined } = Deno.env,
): string[] {
  return (env.get("CORS_ORIGINS") ?? "").split(",").map((s) => s.trim().replace(/\/+$/, "")).filter(
    Boolean,
  );
}

// A156: x-earmind-test lets Oscar and Toby test the web beta in a real browser (D180: fake audio, never ElevenLabs).
// Anyone can send it outside a browser already; it only ever turns real provider calls off, never on.
const ALLOW_HEADERS = "authorization, apikey, content-type, x-client-info, x-warm, x-earmind-lang, x-earmind-test";
const ALLOW_METHODS = "GET, POST, DELETE, OPTIONS";

export function withCors(
  handler: (req: Request) => Promise<Response>,
  extra: string[] = [],
): (req: Request) => Promise<Response> {
  return async (req) => {
    const origin = req.headers.get("origin");
    if (req.method === "OPTIONS") {
      if (origin && !originAllowed(origin, extra)) return new Response(null, { status: 403 });
      return new Response(null, {
        status: 204,
        headers: {
          "access-control-allow-origin": origin ?? "*",
          "access-control-allow-headers": ALLOW_HEADERS,
          "access-control-allow-methods": ALLOW_METHODS,
          "access-control-max-age": "86400",
          vary: "Origin",
        },
      });
    }
    // D326: every model function is wrapped here, so a test header reaches the model layer (answer/llm/fake.ts) even
    // where the function has no test mode of its own; a function's own (fuller) test context wins
    // Oscar 18:38 fynd 2: a test account (D308, app_metadata/user_metadata.test, set by registerTest) without the
    // header is test traffic too (unverified claims: being marked a test only takes the real model away)
    const t = req.headers.get("x-earmind-test");
    const run = () => handler(req);
    const res = await toUserLanguage(req, await (currentTest() ? run() : t !== null
      ? runWithTest({ test: true, reason: "header", userId: null, mode: testMode(t), tag: testTag(t), header: t }, run)
      : testAccount(req) ? runWithTest({ test: true, reason: "account", userId: testAccount(req) }, run) : run()));
    if (!origin) return res;
    const h = new Headers(res.headers);
    if (originAllowed(origin, extra)) {
      h.set("access-control-allow-origin", origin);
      h.set("access-control-allow-headers", ALLOW_HEADERS);
      h.set("access-control-allow-methods", ALLOW_METHODS);
      h.set("access-control-expose-headers", "retry-after");
    } else {
      h.delete("access-control-allow-origin");
    }
    h.append("vary", "Origin");
    return new Response(res.body, { status: res.status, statusText: res.statusText, headers: h });
  };
}

/** The account id when the (unverified) JWT says the account is a test account (D308), else null. */
function testAccount(req: Request): string | null {
  const c = jwtClaims(req);
  const meta = (k: string) => (c?.[k] as Record<string, unknown> | undefined)?.test === true;
  return meta("app_metadata") || meta("user_metadata") ? (typeof c?.sub === "string" ? c.sub : "") : null;
}

/**
 * Oscar 18:38 fynd 1: a function that calls the model is served as withCors(withTestMode(fn, handler)): the test
 * context (header, test account, script, CI) is set before the model is asked, so answer/llm/fake.ts answers a test.
 */
export function withModelTest(fn: string, handler: (req: Request) => Promise<Response>, extra: string[] = []): (req: Request) => Promise<Response> {
  return withCors(withTestMode(fn, handler), extra);
}

/**
 * K114 (D251): an error's message in the user's language. The code writes them in Swedish; anyone whose device or
 * browser is not Swedish gets the English one (i18n.ts). Only JSON error replies are read; everything else streams on.
 */
async function toUserLanguage(req: Request, res: Response): Promise<Response> {
  if (res.status < 400 || userLang(req) === "sv" || !(res.headers.get("content-type") ?? "").includes("json")) return res;
  const text = await res.text();
  try {
    const j = JSON.parse(text) as { error?: { message?: unknown } };
    const en = typeof j?.error?.message === "string" ? english(j.error.message) : null;
    if (!en) return new Response(text, { status: res.status, statusText: res.statusText, headers: res.headers });
    j.error!.message = en;
    const h = new Headers(res.headers);
    h.delete("content-length");
    return new Response(JSON.stringify(j), { status: res.status, statusText: res.statusText, headers: h });
  } catch {
    return new Response(text, { status: res.status, statusText: res.statusText, headers: res.headers });
  }
}
