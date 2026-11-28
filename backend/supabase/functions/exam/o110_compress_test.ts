// Oscar O110 F1–F4 (Komprimera on school notes, K120/D259): already short notes are made longer; a long reply can be
// cut at the token cap unseen; OCR errors and formulas are not mentioned in the prompt. A pretend model only.
import { assert, assertEquals } from "jsr:@std/assert@1.0.8";
import { MemoryRateLimiter } from "../_shared/ratelimit.ts";
import type { LLMChunk, LLMProvider, LLMRequest } from "../answer/llm/types.ts";
import { createExamHandler, SYSTEM_PROMPT_COMPRESS } from "./handler.ts";
import { mapAnthropicEvent } from "../answer/llm/anthropic.ts";

function world(reply: string, stopReason?: string) {
  const seen: LLMRequest[] = [];
  const provider: LLMProvider = {
    name: "fake", model: "claude-haiku-5-5",
    stream(r: LLMRequest): AsyncIterable<LLMChunk> {
      seen.push(r);
      return (async function* () {
        yield { type: "text", text: reply } as LLMChunk;
        yield { type: "usage", inputTokens: 300, outputTokens: 120, ...(stopReason ? { stopReason } : {}) } as LLMChunk;
      })();
    },
  };
  const h = createExamHandler({ authenticate: () => Promise.resolve({ id: "u-o110", isAnonymous: true }), rateLimiter: new MemoryRateLimiter(), provider, recordUsage: () => {} });
  const call = async (text: string) => {
    const res = await h(new Request("http://x/exam", { method: "POST", headers: { "content-type": "application/json", "x-forwarded-for": "1.2.3.5" }, body: JSON.stringify({ action: "compress", text }) }));
    return { status: res.status, body: await res.json() };
  };
  return { call, seen };
}
const NOTES = "Franska revolutionen\n- Började 1789\n- Ludvig XVI avrättades 1793";

Deno.test("O110 F1: the prompt keeps short notes about as long; the reply says whether the text got shorter", async () => {
  assert(/already short notes[^.]*keep[^.]*about as long/i.test(SYSTEM_PROMPT_COMPRESS), SYSTEM_PROMPT_COMPRESS);
  const longer = await world("Franska revolutionen började 1789, och Ludvig XVI avrättades 1793.").call(NOTES);
  assertEquals([longer.status, longer.body.shorter], [200, false]);
  const shorter = await world("Revolutionen 1789; Ludvig XVI dog 1793.").call(NOTES);
  assertEquals(shorter.body.shorter, true);
});

Deno.test("O110 F2: a reply cut at the token cap ends at its last whole sentence and says so; the cap fits 1.5 times the text", async () => {
  const w = world("Första meningen är hel. Andra meningen är också hel. Tredje meningen bröts av mitt i", "max_tokens");
  const r = await w.call("x".repeat(3000));
  assertEquals([r.body.text, r.body.truncated], ["Första meningen är hel. Andra meningen är också hel.", true]);
  assert(w.seen[0].maxTokens >= Math.ceil(3000 * 1.5 / 3.5), String(w.seen[0].maxTokens));
  const ok = await world("Hel mening.", "end_turn").call("Kort text som ska bli kortare.");
  assertEquals(ok.body.truncated, undefined);
});

Deno.test("O110 F3/F4: the prompt mends obvious photo reading errors and keeps formulas as written (the voice reads them)", () => {
  assert(/reading errors from a photo/i.test(SYSTEM_PROMPT_COMPRESS));
  assert(/formulas, units and symbols as written/i.test(SYSTEM_PROMPT_COMPRESS));
});

Deno.test("O110 F2: the Anthropic stream passes the stop reason on", () => {
  assertEquals(mapAnthropicEvent({ type: "message_delta", delta: { stop_reason: "max_tokens" }, usage: { output_tokens: 9 } }), { type: "usage", outputTokens: 9, stopReason: "max_tokens" });
});
