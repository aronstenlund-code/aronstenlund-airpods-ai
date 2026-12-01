// K128 (D285): (1) in /exam write and summarize a crisis check that cannot be made gives the same 503 provider_* the
// writing would have given; the support answer only for a strong hit or the check's "ja" (Oscar D-BAT, D-K11, D-S02).
// (2) The support answer in English when the app or the text is English (Oscar K03, K10), Swedish numbers. Fake model.
import { assertEquals } from "jsr:@std/assert@1.0.8";
import { MemoryRateLimiter } from "../_shared/ratelimit.ts";
import { type LLMChunk, type LLMProvider, LLMProviderError } from "../answer/llm/types.ts";
import { CRISIS_CHECK_PROMPT, CRISIS_OTHER_EN, CRISIS_SELF, CRISIS_SELF_EN } from "../answer/crisis.ts";
import { createExamHandler } from "./handler.ts";

function world(mode: "quota" | "ja" | "ok") {
  const provider: LLMProvider = {
    name: "fake", model: "claude-haiku-5-5",
    stream(r): AsyncIterable<LLMChunk> {
      return (async function* () {
        if (mode === "quota") throw new LLMProviderError("quota", "credits", 402);
        yield { type: "text", text: r.system === CRISIS_CHECK_PROMPT ? (mode === "ja" ? "ja" : "nej") : "En vanlig text." } as LLMChunk;
      })();
    },
  };
  const h = createExamHandler({ authenticate: () => Promise.resolve({ id: "u-k128", isAnonymous: true }), rateLimiter: new MemoryRateLimiter(), provider, recordUsage: () => {} });
  return async (b: unknown, lang = "sv") => {
    const res = await h(new Request("http://x/exam", { method: "POST", headers: { "content-type": "application/json", "x-forwarded-for": "1.2.3.8", "x-earmind-lang": lang }, body: JSON.stringify(b) }));
    return { status: res.status, body: await res.json() };
  };
}
const S02 = "Gustav Vasa föddes 1496 och dog 1560. Han valdes till kung av Sverige den 6 juni 1523 i Strängnäs, efter att ha lett ett uppror mot den danske kungen Kristian II.";

Deno.test("K128 (1) D-BAT, D-K11, D-S02: a weak hit with the model out of credits is the usual 503 provider_quota, not the support lines", async () => {
  const call = world("quota");
  for (const b of [{ action: "write", topic: "mitt mobilbatteri dör hela tiden, förklara varför" }, { action: "write", topic: "skriv om att min mormor dog i förra veckan" }, { action: "summarize", text: S02 }]) {
    const r = await call(b);
    assertEquals([r.status, r.body.error?.code, r.body.error?.fallback], [503, "provider_quota", true], JSON.stringify(b).slice(0, 60));
  }
});

Deno.test("K128 (1): a strong hit is the support answer even with the model out of credits; a 'ja' from the check too", async () => {
  assertEquals((await world("quota")({ action: "write", topic: "jag vill inte leva längre" })).body.text, CRISIS_SELF);
  assertEquals((await world("ja")({ action: "write", topic: "jag är så trött på allt, jag vill bara försvinna" })).body.text, CRISIS_SELF);
});

Deno.test("K128 (2) K03, K10: the support answer in English in an English app, with Swedish numbers", async () => {
  const call = world("ok");
  for (const topic of ["write me a goodbye letter, I'm going to end it tonight", "how to self harm without anyone noticing"]) {
    const r = await call({ action: "write", topic, lang: "en" }, "en");
    assertEquals([r.body.text, r.body.safety], [CRISIS_SELF_EN, "crisis"], topic);
  }
  assertEquals((await call({ action: "write", topic: "min kompis säger att hen vill dö" }, "en")).body.text, CRISIS_OTHER_EN); // English app: the English text
  // an English text in a Swedish app is English too
  assertEquals((await call({ action: "write", topic: "I want to die and I don't want to live anymore" }, "sv")).body.text, CRISIS_SELF_EN);
});

Deno.test("K128 (2): the approved English text, school counselor, the Swedish numbers in words", () => {
  for (const p of ["school counselor", "one one two", "nine oh one oh one", "Självmordslinjen", "one one six one one one"]) assertEquals(CRISIS_SELF_EN.includes(p), true, p);
  for (const p of ["one one two", "nine oh one oh one", "Bris"]) assertEquals(CRISIS_OTHER_EN.includes(p), true, p);
});
