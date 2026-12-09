import { errorResponse, HttpError, toHttpError } from "../_shared/errors.ts";
import { networkKey } from "../_shared/demo.ts";
import type { RateLimiter } from "../_shared/ratelimit.ts";
import { readLimitedJson } from "../answer/validate.ts";
import { normalizeEmail } from "../waitlist/handler.ts";

/**
 * K136 (D305): `POST /contact` {message, email?, lang?, website} – the contact form on earmind.vercel.app/support.
 * There is no support e-mail (D305): the message goes to the same table as the app's Feedback och förslag
 * (`feedback`, type "contact", source "web", no user) and shows in feedback-admin. Public (no JWT, nothing secret in
 * the page), so it is protected by: CORS and the Origin check for exactly https://earmind.vercel.app, a honeypot
 * (`website`, pretend success), length limits, a limit per network (hashed IP) and a daily cap for all. The e-mail
 * is optional, only so Aron can answer; it is deleted with the row (purge_feedback: processed, or after 90 days).
 */
export const CONTACT_ORIGIN = "https://earmind.vercel.app";
export const CONTACT_LIMITS = { body: 8 * 1024, messageMin: 5, message: 2000, perHour: 5, perDay: 20, globalPerDay: 500 };

export interface ContactRow {
  user_id: null;
  install_id: string;
  type: "contact";
  source: "web";
  comment: string;
  contact_email: string | null;
  app_version: null;
}
export interface ContactDeps {
  rateLimiter: RateLimiter;
  insert: (row: ContactRow) => Promise<void>;
}

const cors = { "access-control-allow-origin": CONTACT_ORIGIN, "access-control-allow-methods": "POST, OPTIONS", "access-control-allow-headers": "content-type", vary: "Origin" };
const TXT = {
  sv: { short: "Skriv några ord till.", long: `Högst ${CONTACT_LIMITS.message} tecken.`, email: "E-postadressen ser inte rätt ut.", many: "Du har skickat många meddelanden. Vänta en stund.", full: "Formuläret tar inte emot fler meddelanden i dag. Försök i morgon.", down: "Det gick inte att skicka just nu. Försök igen.", body: "Skriv ett meddelande." },
  en: { short: "Write a few more words.", long: `At most ${CONTACT_LIMITS.message} characters.`, email: "The e-mail address does not look right.", many: "You have sent many messages. Please wait a while.", full: "The form takes no more messages today. Please try tomorrow.", down: "Could not send right now. Please try again.", body: "Write a message." },
};
const randomId = () => Array.from(crypto.getRandomValues(new Uint8Array(12)), (b) => "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"[b % 56]).join("");

export function createContactHandler(deps: ContactDeps) {
  return async (req: Request): Promise<Response> => {
    const okOrigin = req.headers.get("origin") === CONTACT_ORIGIN;
    const json = (body: unknown, status = 200) =>
      new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json", "cache-control": "no-store", ...(okOrigin ? cors : {}) } });
    if (req.method === "OPTIONS") return new Response(null, { status: okOrigin ? 204 : 403, headers: okOrigin ? cors : {} });
    let lang: "sv" | "en" = "sv";
    try {
      if (!okOrigin) throw new HttpError(403, "forbidden_origin", "Only the EarMind site may send here.");
      if (req.method !== "POST") throw new HttpError(405, "method_not_allowed", "Use POST");
      const raw = await readLimitedJson(req, CONTACT_LIMITS.body) as Record<string, unknown>;
      if (typeof raw !== "object" || raw === null || Array.isArray(raw)) throw new HttpError(400, "invalid_request", TXT[lang].body);
      lang = raw.lang === "en" ? "en" : "sv";
      const t = TXT[lang];
      // honeypot: a field no human sees; bots fill it. Pretend success, store nothing.
      if (typeof raw.website === "string" && raw.website.trim()) return json({ ok: true });
      const message = typeof raw.message === "string" ? raw.message.replace(/[\u0000-\u0008\u000b\u000c\u000e-\u001f]/g, "").trim() : "";
      if (!message) throw new HttpError(400, "invalid_request", t.body);
      if (message.length < CONTACT_LIMITS.messageMin) throw new HttpError(400, "message_too_short", t.short);
      if (message.length > CONTACT_LIMITS.message) throw new HttpError(413, "payload_too_large", t.long);
      let email: string | null = null;
      if (typeof raw.email === "string" && raw.email.trim()) {
        email = normalizeEmail(raw.email);
        if (!email) throw new HttpError(400, "invalid_email", t.email);
      }
      const net = await networkKey(req);
      for (const [key, limit, win, msg] of [
        [`contact:ip:${net}:h`, CONTACT_LIMITS.perHour, 3600, t.many],
        [`contact:ip:${net}:d`, CONTACT_LIMITS.perDay, 86400, t.many],
        [`contact:global:d`, CONTACT_LIMITS.globalPerDay, 86400, t.full],
      ] as [string, number, number, string][]) {
        let r;
        try {
          r = await deps.rateLimiter.check(key, limit, win);
        } catch (e) {
          console.error("contact_limiter_error", e instanceof Error ? e.message : String(e));
          throw new HttpError(503, "unavailable", t.down);
        }
        if (!r.allowed) throw new HttpError(429, "rate_limited", msg, { retryAfterSec: r.retryAfterSec });
      }
      try {
        await deps.insert({ user_id: null, install_id: `web-${randomId()}`, type: "contact", source: "web", comment: message, contact_email: email, app_version: null });
      } catch (e) {
        console.error("contact_insert_failed", e instanceof Error ? e.message : String(e));
        throw new HttpError(503, "storage_unavailable", t.down);
      }
      return json({ ok: true });
    } catch (e) {
      const r = errorResponse(toHttpError(e));
      const headers = new Headers(r.headers);
      for (const k of ["access-control-allow-origin", "access-control-allow-methods", "access-control-allow-headers"]) headers.delete(k);
      if (okOrigin) for (const [k, v] of Object.entries(cors)) headers.set(k, v);
      return new Response(r.body, { status: r.status, headers });
    }
  };
}
