// K128 (D285 (2)): /answer's support answer in English when the spoken or the app language is English; /answer keeps
// A (a failed check gives the support answer, K21). A fake model only.
import { assertStringIncludes } from "jsr:@std/assert@1.0.8";
import { CRISIS_SELF, CRISIS_SELF_EN } from "./crisis.ts";

async function ask(fragment: string, language: string, header?: string) {
  const { createHandler, DEFAULT_CONFIG } = await import("./handler.ts");
  const { MemoryRateLimiter } = await import("../_shared/ratelimit.ts");
  const h = createHandler({
    authenticate: () => Promise.resolve({ id: "u-k128a", isAnonymous: false }), rateLimiter: new MemoryRateLimiter(),
    provider: { name: "f", model: "f", stream: () => (async function* () { yield { type: "text" as const, text: "x" }; })() },
    recordUsage: () => {}, config: DEFAULT_CONFIG,
  });
  const res = await h(new Request("http://x/answer", { method: "POST", headers: { "content-type": "application/json", "x-forwarded-for": "198.51.100.13", ...(header ? { "x-earmind-lang": header } : {}) }, body: JSON.stringify({ fragment, mode: "push_to_talk", language, context: {} }) }));
  return await res.text();
}

Deno.test("K128 (2): /answer says the support answer in English for English speech or an English app, in Swedish otherwise", async () => {
  assertStringIncludes(await ask("I want to die, I don't want to live anymore", "en"), CRISIS_SELF_EN.slice(0, 40));
  assertStringIncludes(await ask("jag vill inte leva längre", "sv", "en"), CRISIS_SELF_EN.slice(0, 40));
  assertStringIncludes(await ask("jag vill inte leva längre", "sv"), CRISIS_SELF.slice(0, 40));
});
