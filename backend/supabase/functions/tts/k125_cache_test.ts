// K125 (1) (D276): /tts never asks ElevenLabs twice for the same text, voice, speed and format when the app asks for the
// saved audio (`cache: true`, notes): a hit is the saved file, with no ElevenLabs call and no characters counted. Live
// answers (no `cache`) are never stored (D48: zero retention). Fake ElevenLabs and an in-memory store only.
import { assert, assertEquals } from "jsr:@std/assert@1.0.8";
import { MemoryRateLimiter } from "../_shared/ratelimit.ts";
import { createTtsHandler, DEFAULT_TTS_CONFIG, ttsCacheKey } from "./handler.ts";

const VOICE = "abcdefghij1234567890";
const OTHER = "zyxwvutsrq0987654321";

function world(opts: { audio?: () => Response; cacheGet?: "slow" | "fail" } = {}) {
  let calls = 0;
  const store = new Map<string, Uint8Array>();
  const pending: Promise<unknown>[] = [];
  const usage: Record<string, unknown>[] = [];
  const rl = new MemoryRateLimiter();
  const h = createTtsHandler({
    authenticate: () => Promise.resolve({ id: "u-k125", isAnonymous: false }),
    rateLimiter: rl,
    apiKey: "xi-fake",
    config: { ...DEFAULT_TTS_CONFIG, voiceId: VOICE, voices: [{ id: OTHER, name: "Other" } as never], fallbackModelId: undefined },
    recordUsage: (r) => void usage.push(r),
    fetchImpl: () => (calls++, Promise.resolve(opts.audio ? opts.audio() : new Response(new Uint8Array([1, 2, 3, calls]), { status: 200, headers: { "content-type": "audio/mpeg" } }))),
    cache: {
      get: (key) => opts.cacheGet === "fail" ? Promise.reject(new Error("storage down")) : opts.cacheGet === "slow" ? new Promise((r) => setTimeout(() => r(store.get(key) ?? null), 5000)) : Promise.resolve(store.get(key) ?? null),
      put: (key, bytes) => (store.set(key, bytes), Promise.resolve()),
    },
    waitUntil: (p) => void pending.push(p),
    cacheLookupMs: 50,
  });
  const post = (body: Record<string, unknown>) =>
    h(new Request("http://x/tts", { method: "POST", headers: { "x-forwarded-for": "198.51.100.5" }, body: JSON.stringify({ language: "sv", ...body }) }));
  const settle = () => Promise.all(pending.splice(0));
  return { post, calls: () => calls, store, settle, usage, rl };
}
const bytes = async (r: Response) => new Uint8Array(await r.arrayBuffer());

Deno.test("K125: the same notes text, voice and speed is made once; the second time is the saved file with no ElevenLabs call", async () => {
  const w = world();
  const body = { text: "Cellkärnan styr cellen.", cache: true, voice_settings: { speed: 0.9 } };
  const first = await w.post(body);
  assertEquals(first.status, 200);
  const a = await bytes(first);
  await w.settle();
  assertEquals([w.calls(), w.store.size], [1, 1]);
  const second = await w.post(body);
  assertEquals([second.status, second.headers.get("x-tts-cache")], [200, "hit"]);
  assertEquals(await bytes(second), a, "the same audio");
  assertEquals(w.calls(), 1, "no second ElevenLabs call");
  assertEquals(w.usage.at(-1)?.status, "cached");
  assertEquals(w.usage.at(-1)?.chars, 0, "nothing counted for reused audio");
});

Deno.test("K125: reused audio counts no characters against the user's budget", async () => {
  const w = world();
  const text = "a".repeat(400);
  await bytes(await w.post({ text, cache: true }));
  await w.settle();
  for (let i = 0; i < 5; i++) assertEquals((await w.post({ text, cache: true })).headers.get("x-tts-cache"), "hit");
  const day = DEFAULT_TTS_CONFIG.limits.perDay;
  const over = await w.rl.check("tts:u:u-k125:d", day, 86400, day - 399);
  assert(!over.allowed, "the first 400 characters were counted");
  const room = await w.rl.check("tts:u:u-k125:d", day, 86400, day - 400);
  assert(room.allowed, "only the first 400 characters were counted (the five hits counted nothing)");
});

Deno.test("K125: another speed, voice, format or text is another file", async () => {
  const w = world();
  const base = { text: "Mitokondrien gör energi.", cache: true };
  for (const b of [base, { ...base, voice_settings: { speed: 1.1 } }, { ...base, voice_id: OTHER }, { ...base, output_format: "mp3_22050_32" }, { ...base, text: "Mitokondrien gör energi åt cellen." }]) {
    await bytes(await w.post(b));
  }
  await w.settle();
  assertEquals([w.calls(), w.store.size], [5, 5]);
  const k1 = await ttsCacheKey({ text: "x", model: "m", voiceId: VOICE, format: "mp3_44100_64", language: "sv", settings: { speed: 1, stability: 0.5 } });
  const k2 = await ttsCacheKey({ text: "x", model: "m", voiceId: VOICE, format: "mp3_44100_64", language: "sv", settings: { stability: 0.5, speed: 1 } });
  assertEquals(k1, k2, "the settings' order does not matter");
});

Deno.test("K125: live answers (no cache flag), the demo and PCM are never stored", async () => {
  const w = world();
  await bytes(await w.post({ text: "Ett svar." }));
  await bytes(await w.post({ text: "Ett svar.", cache: true, source: "demo" }));
  await bytes(await w.post({ text: "Ett svar.", cache: true, output_format: "pcm_24000" })); // the bucket takes mp3 only
  await w.settle();
  assertEquals(w.store.size, 0);
  const again = await w.post({ text: "Ett svar." });
  assertEquals(again.headers.get("x-tts-cache"), null);
  assertEquals(w.calls(), 4);
});

Deno.test("K125: an error, a cut stream or a slow or broken store never stores or blocks audio", async () => {
  const err = world({ audio: () => new Response('{"detail":"boom"}', { status: 500 }) });
  assertEquals((await err.post({ text: "Fel.", cache: true })).status >= 500, true);
  await err.settle();
  assertEquals(err.store.size, 0, "an error is not stored");
  const cut = world({
    audio: () => new Response(new ReadableStream({ start(c) { c.enqueue(new Uint8Array([9])); c.error(new Error("cut")); } }), { status: 200, headers: { "content-type": "audio/mpeg" } }),
  });
  const r = await cut.post({ text: "Avbrutet.", cache: true });
  await r.arrayBuffer().catch(() => {});
  await cut.settle().catch(() => {});
  assertEquals(cut.store.size, 0, "half a file is never stored");
  const slow = world({ cacheGet: "slow" });
  const t0 = performance.now();
  assertEquals((await slow.post({ text: "Långsamt.", cache: true })).status, 200);
  assert(performance.now() - t0 < 1000, "a slow store is a miss, not a wait");
  const broken = world({ cacheGet: "fail" });
  assertEquals((await broken.post({ text: "Trasigt.", cache: true })).status, 200);
});
