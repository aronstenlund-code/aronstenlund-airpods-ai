// D326 (3), Oscar's D323 granskning: lower total caps until there is real traffic (answer 1 000 and exam 1 500
// weighted units a day), and exam gets the same new-account limit as answer (40 an hour during the first 10 minutes).
// A pretend model only (no real calls, D258).
import { assert, assertEquals } from "jsr:@std/assert@1.0.8";
import type { RateLimiter, RateResult } from "../_shared/ratelimit.ts";
import type { LLMChunk, LLMProvider } from "../answer/llm/types.ts";
import { DEFAULT_CONFIG } from "../answer/handler.ts";
import { createExamHandler, DEFAULT_EXAM_CONFIG } from "./handler.ts";

Deno.test("D326: the total daily caps are 1 000 (answer) and 1 500 (exam, weighted)", () => {
  assertEquals(DEFAULT_CONFIG.limits.globalPerDay, 1000);
  assertEquals(DEFAULT_EXAM_CONFIG.limits.globalPerDay, 1500);
  assertEquals([DEFAULT_EXAM_CONFIG.newUserAgeSec, DEFAULT_EXAM_CONFIG.newUserPerHour],
    [DEFAULT_CONFIG.appGuard!.newUserAgeSec, DEFAULT_CONFIG.appGuard!.newUserPerHour], "the same as answer");
});

function world(sessionStartSec: number) {
  const checks: { key: string; limit: number }[] = [];
  const rateLimiter: RateLimiter = {
    check(key: string, limit: number): Promise<RateResult> {
      checks.push({ key, limit });
      return Promise.resolve({ allowed: true, retryAfterSec: 0 });
    },
  };
  const provider: LLMProvider = {
    name: "fake", model: "claude-haiku-5-5",
    stream(): AsyncIterable<LLMChunk> {
      return (async function* () {
        yield { type: "text", text: "Kortare text om växter och ljus." } as LLMChunk;
      })();
    },
  };
  const h = createExamHandler({ authenticate: () => Promise.resolve({ id: "u1", isAnonymous: true, sessionStartSec }), rateLimiter, provider });
  const call = (b: unknown) =>
    h(new Request("http://x/exam", { method: "POST", headers: { "content-type": "application/json", "x-forwarded-for": "1.2.3.4" }, body: JSON.stringify(b) }));
  return { call, checks };
}
const TEXT = "Fotosyntesen är den process där växter tar upp ljus och bildar glukos och syre av vatten och koldioxid.";
const now = () => Math.floor(Date.now() / 1000);

for (const b of [{ action: "compress", text: TEXT }, { action: "hint", question: "Vad är fotosyntes?" }]) {
  Deno.test(`D326: exam ${b.action} has answer's new-account limit for a new session, none for an old one`, async () => {
    const fresh = world(now() - 60);
    await (await fresh.call(b)).body?.cancel();
    const nu = fresh.checks.find((c) => c.key.includes(":new:u:u1:"));
    assert(nu, fresh.checks.map((c) => c.key).join(","));
    assertEquals(nu.limit, 40);
    assertEquals(fresh.checks.find((c) => c.key.endsWith(":global:d"))?.limit, 1500);
    const old = world(now() - 3600);
    await (await old.call(b)).body?.cancel();
    assert(old.checks.length > 0 && !old.checks.some((c) => c.key.includes(":new:u:")));
  });
}
