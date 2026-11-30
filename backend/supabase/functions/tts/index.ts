// POST /functions/v1/tts  - streams ElevenLabs audio (TTS only; never ElevenLabs Agents).
import { demoCapsFromEnv } from "../_shared/demo.ts";
import { secret } from "../_shared/secrets.ts";
import { extraOriginsFromEnv, withCors } from "../_shared/cors.ts";
import { withWebGuard } from "../_shared/webguard.ts";
import { createJwtAuthenticator } from "../_shared/auth.ts";
import { MemoryRateLimiter, SupabaseRateLimiter } from "../_shared/ratelimit.ts";
import { restDbFromEnv } from "../_shared/restdb.ts";
import { envInt, supabaseUsageSink } from "../_shared/usage.ts";
import { createTtsHandler, DEFAULT_TTS_CONFIG } from "./handler.ts";
import { parseVoices } from "./voices.ts";
import { CORS_HEADERS } from "../_shared/errors.ts";
import { guardedFetch, silentMp3, withTestMode } from "../_shared/testmode.ts";

const env = Deno.env;

// Open the TLS connection to ElevenLabs while the isolate boots (unauthenticated GET; no credits used).
const warmUpstream = () =>
  void fetch(`${env.get("ELEVENLABS_BASE_URL") || "https://api.elevenlabs.io"}/v1/models`).then((
    r,
  ) => r.body?.cancel()).catch(() => {});
warmUpstream();
const db = restDbFromEnv();
const { voices, errors: voiceErrors } = parseVoices(env.get("ELEVENLABS_VOICES"));
if (voiceErrors.length) console.error("ELEVENLABS_VOICES problems:", voiceErrors.join("; "));

// K125 (1) (D276): saved notes audio in the drill_audio bucket under tts/ (service role; the bucket is private)
const storageBase = (env.get("SUPABASE_URL") ?? "").replace(/\/+$/, "");
const serviceKey = env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const ttsPath = (key: string) => `tts/${key.slice(0, 2)}/${key}.mp3`;
const storageHeaders = (extra: Record<string, string> = {}) => ({ apikey: serviceKey, authorization: `Bearer ${serviceKey}`, ...extra });
const ttsCache = storageBase && serviceKey
  ? {
    get: async (key: string) => {
      const r = await fetch(`${storageBase}/storage/v1/object/drill_audio/${ttsPath(key)}`, { headers: storageHeaders() });
      if (!r.ok) {
        await r.body?.cancel();
        return null;
      }
      return new Uint8Array(await r.arrayBuffer());
    },
    // K127 (D282): a drill part's own file, read only (the same audio is never saved twice; nothing is deleted)
    getDrill: async (hash: string) => {
      const r = await fetch(`${storageBase}/storage/v1/object/drill_audio/${hash.slice(0, 2)}/${hash}.mp3`, { headers: storageHeaders() });
      if (!r.ok) {
        await r.body?.cancel();
        return null;
      }
      return new Uint8Array(await r.arrayBuffer());
    },
    put: async (key: string, bytes: Uint8Array) => {
      const r = await fetch(`${storageBase}/storage/v1/object/drill_audio/${ttsPath(key)}`, {
        method: "POST",
        headers: storageHeaders({ "content-type": "audio/mpeg", "x-upsert": "true" }),
        body: new Uint8Array(bytes),
      });
      await r.body?.cancel();
      if (!r.ok) throw new Error(`storage upload ${r.status}`);
    },
  }
  : undefined;

const handler = createTtsHandler({
  authenticate: createJwtAuthenticator({
    supabaseUrl: env.get("SUPABASE_URL")!,
    hs256Secret: env.get("SUPABASE_JWT_SECRET"),
  }),
  rateLimiter: new SupabaseRateLimiter(db),
  localLimiter: new MemoryRateLimiter(),
  warm: warmUpstream,
  apiKey: secret(env, "ELEVENLABS_API_KEY"),
  recordUsage: supabaseUsageSink(db),
  demo: demoCapsFromEnv(env),
  fetchImpl: guardedFetch(fetch, "tts"), // K62b: a test request that gets this far throws
  cache: ttsCache,
  config: {
    voiceId: env.get("ELEVENLABS_VOICE_ID") ?? null,
    voices,
    baseUrl: env.get("ELEVENLABS_BASE_URL") || undefined,
    modelId: env.get("ELEVENLABS_MODEL_ID") ?? DEFAULT_TTS_CONFIG.modelId,
    fallbackModelId: env.get("ELEVENLABS_FALLBACK_MODEL_ID") ?? DEFAULT_TTS_CONFIG.fallbackModelId,
    limits: {
      perMinute: envInt(env, "TTS_CHARS_PER_MINUTE", DEFAULT_TTS_CONFIG.limits.perMinute),
      perDay: envInt(env, "TTS_CHARS_PER_DAY", DEFAULT_TTS_CONFIG.limits.perDay),
      globalPerDay: envInt(env, "TTS_GLOBAL_CHARS_PER_DAY", DEFAULT_TTS_CONFIG.limits.globalPerDay),
    },
    networkCharsPerDay: envInt(env, "TTS_CHARS_PER_NETWORK_PER_DAY", DEFAULT_TTS_CONFIG.networkCharsPerDay!),
  },
});

// K62b (D180): test traffic gets one second of silence, never ElevenLabs
const fake = (req: Request, info: { mode?: string | null }) =>
  req.method === "POST" && info.mode === "unavailable"
    ? new Response(JSON.stringify({ error: { code: "tts_unavailable", message: "TTS credits exhausted (test: x-earmind-test: unavailable)", fallback: true } }), {
      status: 503, headers: { "content-type": "application/json", "x-earmind-fake": "1", ...CORS_HEADERS },
    })
    : req.method === "POST"
    ? new Response(silentMp3(1), { status: 200, headers: { "content-type": "audio/mpeg", "cache-control": "no-store", "x-earmind-fake": "1", ...CORS_HEADERS } })
    : null;
// K114 (D249): web beta accounts per network
Deno.serve(withCors(withWebGuard(withTestMode("tts", handler, { fake }), { limiter: new SupabaseRateLimiter(db), extraOrigins: extraOriginsFromEnv(), demo: true }), extraOriginsFromEnv()));
