// D328 (Oscar L2, reports/qa/2026-12-12-1940-oscar-d326-testlage-fem.md): (1) the budget is checked BEFORE ElevenLabs is
// asked: a request over the budget never reaches it; (2) the fallback model is used only when the first call cannot
// have been billed (5xx or a network error before the first byte), never after the first-byte time: a slow start
// stays on the default model (one call, one charge). Fake ElevenLabs only, 0 real calls (D180).
import { assertEquals } from "jsr:@std/assert@1.0.8";
import type { RateLimiter } from "../_shared/ratelimit.ts";
import { createTtsHandler, DEFAULT_TTS_CONFIG, type TtsDeps } from "./handler.ts";

const VOICE = "abcdefghij1234567890";
const audio = () => new Response(new Uint8Array([9]), { status: 200, headers: { "content-type": "audio/mpeg" } });
function setup(fetchImpl: (model: string, init: RequestInit) => Promise<Response>, over: Partial<TtsDeps> = {}) {
  const models: string[] = [];
  const deps: TtsDeps = {
    authenticate: () => Promise.resolve({ id: "u1", isAnonymous: true }),
    rateLimiter: { check: () => Promise.resolve({ allowed: true, retryAfterSec: 0 }) } as RateLimiter,
    apiKey: "xi-test",
    recordUsage: () => {},
    config: { ...DEFAULT_TTS_CONFIG, voiceId: VOICE, voices: [] },
    fetchImpl: ((_u: string, init: RequestInit) => {
      const m = JSON.parse(init.body as string).model_id;
      models.push(m);
      return fetchImpl(m, init);
    }) as typeof fetch,
    ...over,
  };
  const h = createTtsHandler(deps);
  const call = async () => {
    const r = await h(new Request("http://x/tts", { method: "POST", body: JSON.stringify({ text: "Sju.", language: "sv" }) }));
    const status = r.status;
    await r.arrayBuffer();
    return { status, model: r.headers.get("x-tts-model") };
  };
  return { call, models };
}

Deno.test("D328 (1): over the budget = 429 and ElevenLabs is never asked", async () => {
  const denied: RateLimiter = { check: () => Promise.resolve({ allowed: false, retryAfterSec: 60 }) };
  const t = setup(() => Promise.resolve(audio()), { rateLimiter: denied });
  assertEquals((await t.call()).status, 429);
  assertEquals(t.models, [], "no request to ElevenLabs");
});

Deno.test("D328 (1): the budget is decided before the request starts", async () => {
  const order: string[] = [];
  const slowBudget: RateLimiter = {
    check: async () => {
      order.push("budget");
      await new Promise((r) => setTimeout(r, 20));
      order.push("budget done");
      return { allowed: true, retryAfterSec: 0 };
    },
  };
  const t = setup(() => (order.push("elevenlabs"), Promise.resolve(audio())), { rateLimiter: slowBudget });
  assertEquals((await t.call()).status, 200);
  assertEquals(order.indexOf("elevenlabs") > order.lastIndexOf("budget done"), true, order.join(","));
});

Deno.test("D328 (2): a slow first byte stays on the default model (one call, no second charge)", async () => {
  const t = setup(() => new Promise((r) => setTimeout(() => r(audio()), 120))); // later than the old first-byte time would have allowed in a test
  const r = await t.call();
  assertEquals([r.status, r.model], [200, "eleven_v4_turbo"]);
  assertEquals(t.models, ["eleven_v4_turbo"]);
});

Deno.test("D328 (2): a 5xx or a network error before the first byte still goes once to the fallback", async () => {
  const t5 = setup((m) => Promise.resolve(m === "eleven_v4_turbo" ? new Response("boom", { status: 503 }) : audio()));
  assertEquals((await t5.call()).model, "eleven_flash_v2_5");
  assertEquals(t5.models, ["eleven_v4_turbo", "eleven_flash_v2_5"]);
  const tn = setup((m) => m === "eleven_v4_turbo" ? Promise.reject(new TypeError("connection reset")) : Promise.resolve(audio()));
  assertEquals((await tn.call()).model, "eleven_flash_v2_5");
  assertEquals(tn.models, ["eleven_v4_turbo", "eleven_flash_v2_5"]);
});
