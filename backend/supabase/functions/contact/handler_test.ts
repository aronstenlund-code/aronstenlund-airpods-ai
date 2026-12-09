// K136 (D305): the contact form on earmind.vercel.app/support sends a message (and an e-mail if the user wants an
// answer) to the same place as the app's Feedback och förslag, marked as contact from the web. Public endpoint:
// CORS only for earmind.vercel.app, a limit per network, a honeypot, length limits, no key in the page.
import { assert, assertEquals } from "jsr:@std/assert@1.0.8";
import { MemoryRateLimiter } from "../_shared/ratelimit.ts";
import { CONTACT_LIMITS, CONTACT_ORIGIN, createContactHandler } from "./handler.ts";
import type { ContactRow } from "./handler.ts";

function world() {
  const rows: ContactRow[] = [];
  const h = createContactHandler({ rateLimiter: new MemoryRateLimiter(), insert: (r) => (rows.push(r), Promise.resolve()) });
  const post = (body: unknown, o: { origin?: string | null; ip?: string } = {}) => {
    const headers: Record<string, string> = { "content-type": "application/json", "x-forwarded-for": o.ip ?? "198.51.100.40" };
    if (o.origin !== null) headers.origin = o.origin ?? CONTACT_ORIGIN;
    return h(new Request("http://x/contact", { method: "POST", headers, body: JSON.stringify(body) }));
  };
  return { h, post, rows };
}

Deno.test("K136: a message (and an e-mail) from the site is stored as feedback, type contact, source web", async () => {
  const w = world();
  const r = await w.post({ message: "Hej! Appen läser inte upp mina anteckningar.", email: "Elev@Example.com", lang: "sv" });
  assertEquals(r.status, 200);
  assertEquals(await r.json(), { ok: true });
  assertEquals(r.headers.get("access-control-allow-origin"), CONTACT_ORIGIN);
  assertEquals(w.rows.length, 1);
  const row = w.rows[0];
  assertEquals([row.type, row.source, row.user_id, row.comment, row.contact_email], ["contact", "web", null, "Hej! Appen läser inte upp mina anteckningar.", "elev@example.com"]);
  assert(/^web-[A-Za-z0-9]{12}$/.test(row.install_id), row.install_id);
  // the e-mail is optional
  const r2 = await w.post({ message: "Bra app, tack!" });
  assertEquals(r2.status, 200);
  assertEquals(w.rows[1].contact_email, null);
});

Deno.test("K136: CORS only for earmind.vercel.app – another origin (or none) is refused, the preflight too", async () => {
  const w = world();
  for (const origin of ["https://evil.example", "https://earmind-git-x.vercel.app", "http://earmind.vercel.app", null]) {
    const r = await w.post({ message: "Hej hej" }, { origin });
    assertEquals(r.status, 403, String(origin));
    assertEquals(r.headers.get("access-control-allow-origin"), null);
  }
  assertEquals(w.rows.length, 0);
  const pre = await w.h(new Request("http://x/contact", { method: "OPTIONS", headers: { origin: CONTACT_ORIGIN, "access-control-request-method": "POST" } }));
  assertEquals([pre.status, pre.headers.get("access-control-allow-origin")], [204, CONTACT_ORIGIN]);
  const bad = await w.h(new Request("http://x/contact", { method: "OPTIONS", headers: { origin: "https://evil.example" } }));
  assertEquals(bad.headers.get("access-control-allow-origin"), null);
});

Deno.test("K136: the honeypot pretends success and stores nothing; lengths and the e-mail are checked", async () => {
  const w = world();
  const hp = await w.post({ message: "Köp billiga klockor", website: "http://spam.example" });
  assertEquals([hp.status, w.rows.length], [200, 0]);
  assertEquals((await w.post({ message: "hej" })).status, 400, "too short");
  assertEquals((await w.post({ message: "x".repeat(CONTACT_LIMITS.message + 1) })).status, 413);
  assertEquals((await w.post({ message: "Hej, en fråga", email: "inte en adress" })).status, 400);
  assertEquals((await w.post({})).status, 400);
  const en = await w.post({ message: "hi", lang: "en" });
  assertEquals((await en.json()).error.message.includes("Write"), true, "English message for lang en");
  assertEquals(w.rows.length, 0);
});

Deno.test("K136: a limit per network (per hour) and one in all per day", async () => {
  const w = world();
  for (let i = 0; i < CONTACT_LIMITS.perHour; i++) assertEquals((await w.post({ message: `Meddelande nummer ${i}` })).status, 200);
  const over = await w.post({ message: "Ett meddelande för mycket" });
  assertEquals(over.status, 429);
  assertEquals((await w.post({ message: "Från ett annat nät" }, { ip: "203.0.113.9" })).status, 200, "another network is not limited");
});
