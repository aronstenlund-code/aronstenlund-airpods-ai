// D335: cache first in /tts. Saved audio that is slow to read (a long file) is still played instead of being made again
// with ElevenLabs (before: a lookup over 800 ms counted as a miss and the text was made and billed again); the saved
// file answers as soon as it is found, without waiting for the drill-file lookup; a lookup that gives up is logged.
// Fake ElevenLabs and an in-memory store only (D180): 0 real calls.
import { assert, assertEquals } from "jsr:@std/assert@1.0.8";
import { MemoryRateLimiter } from "../_shared/ratelimit.ts";
import { createTtsHandler, DEFAULT_TTS_CONFIG, drillAudioHash, TTS_CACHE_LOOKUP_MS, ttsCacheKey } from "./handler.ts";

const VOICE = "abcdefghij1234567890";
const timers = new Set<ReturnType<typeof setTimeout>>();
const later = <T>(ms: number, v: T) => new Promise<T>((r) => {
  const id = setTimeout(() => (timers.delete(id), r(v)), ms);
  timers.add(id);
});
const clear = () => (timers.forEach((t) => clearTimeout(t)), timers.clear());

function world(opts: { getMs?: number; drillMs?: number; lookupMs?: number } = {}) {
  let calls = 0;
  const store = new Map<string, Uint8Array>();
  const drills = new Map<string, Uint8Array>();
  const pending: Promise<unknown>[] = [];
  const h = createTtsHandler({
    authenticate: () => Promise.resolve({ id: "u-d335", isAnonymous: false }),
    rateLimiter: new MemoryRateLimiter(),
    apiKey: "xi-fake",
    config: { ...DEFAULT_TTS_CONFIG, voiceId: VOICE, voices: [], fallbackModelId: undefined },
    recordUsage: () => {},
    fetchImpl: () => (calls++, Promise.resolve(new Response(new Uint8Array([9, 9, 9]), { status: 200, headers: { "content-type": "audio/mpeg" } }))),
    cache: {
      get: (key) => later(opts.getMs ?? 0, store.get(key) ?? null),
      put: (key, bytes) => (store.set(key, bytes), Promise.resolve()),
      getDrill: (hash) => later(opts.drillMs ?? 0, drills.get(hash) ?? null),
    },
    waitUntil: (p) => void pending.push(p),
    ...(opts.lookupMs ? { cacheLookupMs: opts.lookupMs } : {}),
  });
  const post = (body: Record<string, unknown>) =>
    h(new Request("http://x/tts", { method: "POST", headers: { "x-forwarded-for": "198.51.100.7" }, body: JSON.stringify({ language: "sv", ...body }) }));
  return { post, calls: () => calls, store, drills };
}
const key = (text: string, format = "mp3_44100_64") =>
  ttsCacheKey({ text, model: DEFAULT_TTS_CONFIG.modelId, voiceId: VOICE, format, language: "sv", settings: null });

Deno.test("D335: the default lookup waits long enough for a long saved file (several seconds, not 800 ms)", () => {
  assert(TTS_CACHE_LOOKUP_MS >= 3000, String(TTS_CACHE_LOOKUP_MS));
});

Deno.test("D335: saved audio that takes 1.5 s to read is played; ElevenLabs is not asked again", async () => {
  const w = world({ getMs: 1500 });
  const text = "En lång anteckning som redan har ljud.";
  w.store.set(await key(text), new Uint8Array([1, 2, 3]));
  const r = await w.post({ text, cache: true, output_format: "mp3_44100_64" });
  assertEquals([r.status, r.headers.get("x-tts-cache"), w.calls()], [200, "hit", 0]);
  await r.arrayBuffer();
  clear();
});

Deno.test("D335: a drill part's file that takes 1.5 s to read is played; ElevenLabs is not asked again", async () => {
  const w = world({ drillMs: 1500 });
  const text = "Stycket som redan finns som övningsljud.";
  w.drills.set(await drillAudioHash(text, DEFAULT_TTS_CONFIG.modelId, VOICE), new Uint8Array([4, 5, 6]));
  const r = await w.post({ text, cache: true, output_format: "mp3_44100_64" });
  assertEquals([r.status, r.headers.get("x-tts-cache"), w.calls()], [200, "hit-drill", 0]);
  await r.arrayBuffer();
  clear();
});

Deno.test("D335: the saved file answers at once even while the drill-file lookup is still slow", async () => {
  const w = world({ drillMs: 4000 });
  const text = "Sparat ljud som hittas direkt.";
  w.store.set(await key(text), new Uint8Array([7, 7]));
  const t0 = performance.now();
  const r = await w.post({ text, cache: true, output_format: "mp3_44100_64" });
  assertEquals([r.headers.get("x-tts-cache"), w.calls()], ["hit", 0]);
  assert(performance.now() - t0 < 1000, `answered without waiting for the drill lookup (${Math.round(performance.now() - t0)} ms)`);
  await r.arrayBuffer();
  clear();
});

Deno.test("D335: a miss on both lookups answers as soon as both have said no (no waiting for the cap)", async () => {
  const w = world();
  const t0 = performance.now();
  const r = await w.post({ text: "Helt ny text.", cache: true, output_format: "mp3_44100_64" });
  assertEquals([r.headers.get("x-tts-cache"), w.calls()], ["miss", 1]);
  assert(performance.now() - t0 < 1000);
  await r.arrayBuffer();
  clear();
});

Deno.test("D335: a lookup that gives up is logged (tts_cache_slow) and the audio is made as before", async () => {
  const w = world({ getMs: 3000, lookupMs: 50 });
  const lines: string[] = [];
  const warn = console.warn;
  console.warn = (...a: unknown[]) => void lines.push(a.map(String).join(" "));
  try {
    const r = await w.post({ text: "Långsamt lager.", cache: true, output_format: "mp3_44100_64" });
    assertEquals([r.status, w.calls()], [200, 1]);
    await r.arrayBuffer();
  } finally {
    console.warn = warn;
    clear();
  }
  assert(lines.some((l) => l.startsWith("tts_cache_slow")), lines.join("\n"));
});
