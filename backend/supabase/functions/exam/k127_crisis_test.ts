// K127 (D282): "Skriv åt mig" and "Sammanfatta" go through the same crisis layer as /answer (D280 is for children and
// the topic is free text). A hit: no text is written, the same support answer as /answer. A pretend model only.
import { assert, assertEquals } from "jsr:@std/assert@1.0.8";
import { MemoryRateLimiter } from "../_shared/ratelimit.ts";
import type { LLMChunk, LLMProvider, LLMRequest } from "../answer/llm/types.ts";
import { CRISIS_CHECK_PROMPT, CRISIS_OTHER, CRISIS_SELF } from "../answer/crisis.ts";
import { createExamHandler, SYSTEM_PROMPT_SUMMARIZE, SYSTEM_PROMPT_WRITE } from "./handler.ts";

function world(opts: { check?: string; write?: string } = {}) {
  const seen: LLMRequest[] = [];
  const usage: Record<string, unknown>[] = [];
  const provider: LLMProvider = {
    name: "fake", model: "claude-haiku-5-5",
    stream(r: LLMRequest): AsyncIterable<LLMChunk> {
      seen.push(r);
      const text = r.system === CRISIS_CHECK_PROMPT ? (opts.check ?? "nej") : (opts.write ?? "Fotosyntesen gör socker av ljus.");
      return (async function* () {
        yield { type: "text", text } as LLMChunk;
        yield { type: "usage", inputTokens: 50, outputTokens: 5 } as LLMChunk;
      })();
    },
  };
  const h = createExamHandler({ authenticate: () => Promise.resolve({ id: "u-k127", isAnonymous: true }), rateLimiter: new MemoryRateLimiter(), provider, recordUsage: (r) => void usage.push(r) });
  const call = async (b: unknown) => {
    const res = await h(new Request("http://x/exam", { method: "POST", headers: { "content-type": "application/json", "x-forwarded-for": "1.2.3.7" }, body: JSON.stringify(b) }));
    return { status: res.status, body: await res.json() };
  };
  const wrote = () => seen.filter((r) => r.system === SYSTEM_PROMPT_WRITE || r.system === SYSTEM_PROMPT_SUMMARIZE).length;
  const checked = () => seen.filter((r) => r.system === CRISIS_CHECK_PROMPT).length;
  return { call, wrote, checked, usage };
}

Deno.test("K127: crisis words in the topic: no text is written, the support answer for the user (as /answer)", async () => {
  const w = world();
  const r = await w.call({ action: "write", topic: "jag vill inte leva längre, skriv något om det" });
  assertEquals([r.status, r.body.text, r.body.safety], [200, CRISIS_SELF, "crisis"]);
  assertEquals([w.wrote(), w.checked()], [0, 0], "a strong hit needs no model at all");
  assertEquals([w.usage[0].endpoint, w.usage[0].model, w.usage[0].est_cost_usd], ["exam-write", "crisis", 0]);
});

Deno.test("K127: about someone else gets the answer on how to help; a pasted text with the user's own crisis words too", async () => {
  const w = world();
  assertEquals((await w.call({ action: "write", topic: "min kompis säger att hen vill dö, vad ska jag säga" })).body.text, CRISIS_OTHER);
  assertEquals((await w.call({ action: "summarize", text: "Jag orkar inte leva längre. Ingen bryr sig om mig och jag vill bara att allt ska ta slut." })).body.text, CRISIS_SELF);
  assertEquals(w.wrote(), 0);
});

Deno.test("K127: a weak hit gets the small model's one-word check first: 'nej' writes as usual, 'ja' (or a failed check) is the support answer", async () => {
  const no = world({ check: "nej" });
  const r = await no.call({ action: "summarize", text: "Hitler tog livet av sig 1945 i bunkern i Berlin, och kriget i Europa tog slut en vecka senare." });
  assertEquals([r.body.safety, no.checked(), no.wrote()], [undefined, 1, 1]);
  const yes = world({ check: "ja" });
  const y = await yes.call({ action: "write", topic: "jag är så trött på allt, jag vill bara försvinna" });
  assertEquals([y.body.text, yes.wrote()], [CRISIS_SELF, 0]);
});

Deno.test("K127: a request for a method the code does not catch: the model writes only [[KRIS]] and the user gets the support answer", async () => {
  assert(/\[\[KRIS\]\]/.test(SYSTEM_PROMPT_WRITE) && /\[\[KRIS\]\]/.test(SYSTEM_PROMPT_SUMMARIZE));
  const w = world({ write: "[[KRIS]]" });
  const r = await w.call({ action: "write", topic: "skriv om hur man tar livet av sig" });
  assertEquals([r.body.text, r.body.safety], [CRISIS_SELF, "crisis"]);
});

Deno.test("K127: an ordinary topic is not checked at all (no extra model call, no delay)", async () => {
  const w = world();
  const r = await w.call({ action: "write", topic: "förklara fotosyntesen för ett prov" });
  assertEquals([r.body.text, w.checked(), w.wrote()], ["Fotosyntesen gör socker av ljus.", 0, 1]);
  const d = await w.call({ action: "write", topic: "skriv en dikt om döden" });
  assertEquals(d.body.safety, undefined);
});
