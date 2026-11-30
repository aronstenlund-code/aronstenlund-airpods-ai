// K127 (2) (D282): D178 holds – no audio is deleted for its age. Duplicates are merged only where no playback loses its
// file: when a notes request (/tts cache: true) is exactly a drill part's audio (the same spoken text, model and voice,
// mp3_44100_64, no voice settings, Swedish), the drill's own file is played and no second copy is stored.
import { assertEquals } from "jsr:@std/assert@1.0.8";
import { MemoryRateLimiter } from "../_shared/ratelimit.ts";
import { createTtsHandler, DEFAULT_TTS_CONFIG, drillAudioHash, pronounce } from "./handler.ts";
import { audioHash } from "../drill/handler.ts";

const VOICE = "abcdefghij1234567890";

Deno.test("K127: the drill file's name is computed exactly as /drill names it", async () => {
  assertEquals(await drillAudioHash("Cellkärnan styr cellen.", "eleven_v4_turbo", VOICE), await audioHash("Cellkärnan styr cellen.", "eleven_v4_turbo", VOICE));
});

function world(drillFiles: Map<string, Uint8Array>) {
  let calls = 0;
  const store = new Map<string, Uint8Array>();
  const pending: Promise<unknown>[] = [];
  const h = createTtsHandler({
    authenticate: () => Promise.resolve({ id: "u-k127", isAnonymous: false }),
    rateLimiter: new MemoryRateLimiter(),
    apiKey: "xi-fake",
    config: { ...DEFAULT_TTS_CONFIG, voiceId: VOICE, voices: [], fallbackModelId: undefined },
    recordUsage: () => {},
    fetchImpl: () => (calls++, Promise.resolve(new Response(new Uint8Array([7, 7, 7]), { status: 200, headers: { "content-type": "audio/mpeg" } }))),
    cache: {
      get: (k) => Promise.resolve(store.get(k) ?? null),
      put: (k, b) => (store.set(k, b), Promise.resolve()),
      getDrill: (h) => Promise.resolve(drillFiles.get(h) ?? null),
    },
    waitUntil: (p) => void pending.push(p),
    cacheLookupMs: 50,
  });
  const post = (b: Record<string, unknown>) => h(new Request("http://x/tts", { method: "POST", headers: { "x-forwarded-for": "198.51.100.6" }, body: JSON.stringify({ language: "sv", cache: true, ...b }) }));
  return { post, calls: () => calls, store, settle: () => Promise.all(pending.splice(0)) };
}

Deno.test("K127: a notes request that is exactly a drill part's audio plays the drill's file; no ElevenLabs call, no second copy", async () => {
  const text = "Mitokondrien gör energi åt cellen.";
  const drill = new Map([[await drillAudioHash(pronounce(text, "sv"), DEFAULT_TTS_CONFIG.modelId, VOICE), new Uint8Array([1, 2, 3])]]);
  const w = world(drill);
  const r = await w.post({ text });
  assertEquals([r.status, r.headers.get("x-tts-cache")], [200, "hit-drill"]);
  assertEquals(new Uint8Array(await r.arrayBuffer()), new Uint8Array([1, 2, 3]));
  await w.settle();
  assertEquals([w.calls(), w.store.size], [0, 0]);
});

Deno.test("K127: other settings, format or language are not the drill's audio: made and saved as before", async () => {
  const text = "Mitokondrien gör energi åt cellen.";
  const drill = new Map([[await drillAudioHash(pronounce(text, "sv"), DEFAULT_TTS_CONFIG.modelId, VOICE), new Uint8Array([1, 2, 3])]]);
  for (const b of [{ text, voice_settings: { speed: 0.9 } }, { text, output_format: "mp3_22050_32" }, { text, language: "en" }]) {
    const w = world(drill);
    const r = await w.post(b);
    await r.arrayBuffer();
    await w.settle();
    assertEquals([r.headers.get("x-tts-cache"), w.calls(), w.store.size], ["miss", 1, 1], JSON.stringify(b));
  }
});
