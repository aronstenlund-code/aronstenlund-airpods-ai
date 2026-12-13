import { type Authenticator } from "../_shared/auth.ts";
import { logProviderFailure } from "../_shared/secrets.ts";
import { CORS_HEADERS, errorResponse, HttpError, toHttpError } from "../_shared/errors.ts";
import { appChecks, enforceLimits, type Limits, type RateLimiter, userWindows } from "../_shared/ratelimit.ts";
import { readLimitedJson } from "../answer/validate.ts";
import { DEFAULT_DEMO_CAPS, type DemoCaps, enforceDemo, networkKey } from "../_shared/demo.ts";
import { activeVoiceId, isRetired, type Voice, VOICE_ID_RE } from "./voices.ts";
import { webCredits } from "../_shared/webguard.ts";

/**
 * D46 item 9 / K14: models the app, the demo and the evals may ask for, with their metering weight relative to Flash
 * (Flash bills half a credit per character, multilingual one). K14 (owner decision 2026-11-09 21:54): v4 Turbo is
 * the default, Flash the automatic fallback. v4 Turbo bills the same as Flash on our plan (measured with the
 * upstream `character-cost` header, `reports/eval/k14-tts-probe-2026-11-09.json`), see DECISIONS D96.
 */
export const TTS_MODELS: Record<string, number> = {
  eleven_v4_turbo: 1, // K14 measured 2026-11-09: character-cost 42 for 209 chars, same as Flash
  eleven_flash_v2_5: 1,
  eleven_turbo_v2_5: 1,
  eleven_multilingual_v2: 2,
};
/**
 * D48: ask ElevenLabs for zero retention (`enable_logging=false`). Verified live 2026-11-05: the parameter is
 * accepted (HTTP 200) on the current plan; the STT socket answers with a warning that zero retention is only
 * applied for enterprise/trial plans. If a plan ever REJECTS the parameter we drop it silently (once).
 */
let zeroRetention = true;
export function _resetZeroRetention(v = true) {
  zeroRetention = v;
}
/**
 * D67: optional ElevenLabs `voice_settings` (all numbers, validated): stability 0-1 (lower = more varied, can
 * stretch or slur long words; higher = steadier), similarity_boost 0-1, style 0-1, speed 0.7-1.2.
 * Not available in the demo (default settings only).
 */
export function parseVoiceSettings(v: unknown): Record<string, number | boolean> | null {
  if (v === undefined || v === null) return null;
  if (typeof v !== "object" || Array.isArray(v)) {
    throw new HttpError(400, "invalid_request", "voice_settings must be an object");
  }
  const o = v as Record<string, unknown>;
  const out: Record<string, number | boolean> = {};
  const ranges: Record<string, [number, number]> = {
    stability: [0, 1],
    similarity_boost: [0, 1],
    style: [0, 1],
    speed: [0.7, 1.2],
  };
  for (const [k, val] of Object.entries(o)) {
    if (k === "use_speaker_boost") {
      if (typeof val !== "boolean") {
        throw new HttpError(400, "invalid_request", "use_speaker_boost must be a boolean");
      }
      out[k] = val;
    } else if (k in ranges) {
      const [lo, hi] = ranges[k];
      if (typeof val !== "number" || !Number.isFinite(val) || val < lo || val > hi) {
        throw new HttpError(
          400,
          "invalid_request",
          `voice_settings.${k} must be a number between ${lo} and ${hi}`,
        );
      }
      out[k] = val;
    } else {
      throw new HttpError(400, "invalid_request", `unsupported voice_settings field: ${k}`);
    }
  }
  return Object.keys(out).length ? out : null;
}

export const TTS_LIMITS = { bodyBytes: 4 * 1024, text: 500 } as const;

/**
 * K18 part 2 (measured 2026-11-10: 29/30 subject terms heard right through Scribe): spellings that make the voice say a
 * subject term the way a Swedish teacher does, applied to the text sent to ElevenLabs only (the app shows the original).
 * Only terms that were measured wrong; ElevenLabs' own pronunciation dictionaries are not used (no account change).
 */
export const PRONUNCIATION_SV: [RegExp, string][] = [
  [/(?<![\p{L}])plattektonik(\p{L}*)/giu, "platt-tektonik$1"],
];
export function pronounce(text: string, language: string): string {
  if (language !== "sv") return text;
  let t = text;
  for (const [re, to] of PRONUNCIATION_SV) {
    t = t.replace(re, (m, end) => (/^[A-ZÅÄÖ]/u.test(m) ? to.charAt(0).toUpperCase() + to.slice(1) : to).replace("$1", end ?? ""));
  }
  return t;
}
const OUTPUT_FORMATS = new Set(["mp3_22050_32", "mp3_44100_64", "pcm_16000", "pcm_24000"]);
const CONTENT_TYPES: Record<string, string> = { mp3: "audio/mpeg", pcm: "audio/L16" };

export interface TtsConfig {
  /** Default voice (secret ELEVENLABS_VOICE_ID). Falls back to the first allowlisted voice. */
  voiceId: string | null;
  /** Allowlist (secret ELEVENLABS_VOICES). A requested voice_id must be one of these or the default. */
  voices: Voice[];
  /** Override for tests/proxies; default https://api.elevenlabs.io */
  baseUrl?: string;
  modelId: string; // K14: eleven_v4_turbo (~100 ms, Swedish) [docs]
  /** K14: used when the default model fails (5xx, rejected, unreachable or slow); never for quota/auth. */
  fallbackModelId?: string;
  /** Limits are in CHARACTERS (ElevenLabs bills credits per character). */
  limits: Limits;
  /** D79: characters per network (hashed IP) and UTC day for the app; 0 = off. */
  networkCharsPerDay?: number;
}

export const DEFAULT_TTS_CONFIG: Omit<TtsConfig, "voiceId" | "voices"> = {
  modelId: "eleven_v4_turbo",
  fallbackModelId: "eleven_flash_v2_5",
  limits: { perMinute: 1500, perDay: 15000, globalPerDay: 100000 },
  networkCharsPerDay: 30000,
};

export interface TtsDeps {
  authenticate: Authenticator;
  rateLimiter: RateLimiter;
  /** Cheap per-isolate guard (characters/minute) checked before ElevenLabs is called. */
  localLimiter?: RateLimiter;
  apiKey: string | null;
  config: TtsConfig;
  recordUsage: (rec: Record<string, unknown>) => void | Promise<void>;
  fetchImpl?: typeof fetch;
  /** Called for `GET` + `x-warm: 1`: open the upstream connection ahead of time. */
  warm?: () => void;
  /** D62 demo caps (defaults in _shared/demo.ts). */
  demo?: DemoCaps;
  /** K124: the clock for the quota pause (tests); default Date.now. */
  now?: () => number;
  /** K125 (D276): saved audio for requests with `cache: true` (notes); none = nothing is saved or looked up. */
  cache?: TtsCache;
  /** K125: keeps the isolate alive while a new file is saved after the response (EdgeRuntime.waitUntil). */
  waitUntil?: (p: Promise<unknown>) => void;
  /** K125: how long a lookup may take before it counts as a miss (default TTS_CACHE_LOOKUP_MS). */
  cacheLookupMs?: number;
}

/**
 * K125 (1) (D276): a file per exact request, named by the hash of what the voice gets (the spoken text after
 * `pronounce`), the model, the voice, the format, the language and the voice settings (speed included). Only for
 * requests that ask for it (`cache: true`: the app's notes); a live answer is never stored (D48, zero retention).
 * Old files are never deleted (D178); the storage is watched every morning (K59).
 */
export interface TtsCache {
  get(key: string, format: string): Promise<Uint8Array | null>;
  put(key: string, bytes: Uint8Array, format: string, contentType: string): Promise<void>;
  /** K127 (D282): a drill part's own file (drill_audio/xx/<hash>.mp3), read only; never written or deleted here. */
  getDrill?(hash: string): Promise<Uint8Array | null>;
}
/** K127: the name /drill gives a file (drill/handler.ts audioHash): the same text, model and voice, mp3_44100_64. */
export async function drillAudioHash(text: string, model: string, voiceId: string): Promise<string> {
  const data = new TextEncoder().encode(JSON.stringify(["drill-audio-v1", text, model, voiceId, "mp3_44100_64"]));
  const d = new Uint8Array(await crypto.subtle.digest("SHA-256", data));
  return Array.from(d, (b) => b.toString(16).padStart(2, "0")).join("");
}
/**
 * K125, D335: how long the saved-audio lookup may take before it counts as a miss. Cache first: a long saved file can
 * take seconds to read, and a miss makes (and bills) the same text again, so the cap is a safety net for a hung store,
 * not a speed limit (it was 800 ms). A lookup slower than 1 s is logged (tts_cache_lookup), one that gives up too.
 */
export const TTS_CACHE_LOOKUP_MS = 5000;
/** The bucket's own limit (drill_audio: 5 MB, audio/mpeg only); a larger file is streamed but not saved. */
export const TTS_CACHE_MAX_BYTES = 5 * 1024 * 1024;
export async function ttsCacheKey(k: { text: string; model: string; voiceId: string; format: string; language: string; settings: Record<string, number | boolean> | null }): Promise<string> {
  const settings = k.settings ? Object.keys(k.settings).sort().map((x) => [x, k.settings![x]]) : null;
  const data = new TextEncoder().encode(JSON.stringify(["tts-v1", k.text, k.model, k.voiceId, k.format, k.language, settings]));
  const d = new Uint8Array(await crypto.subtle.digest("SHA-256", data));
  return Array.from(d, (b) => b.toString(16).padStart(2, "0")).join("");
}
const platformWaitUntil = (p: Promise<unknown>) => {
  // deno-lint-ignore no-explicit-any
  const wu = (globalThis as any).EdgeRuntime?.waitUntil;
  // deno-lint-ignore no-explicit-any
  if (typeof wu === "function") (globalThis as any).EdgeRuntime.waitUntil(p);
};

/**
 * K124 (D267): ElevenLabs' plan is about 90 000 characters a month. When it says the quota is out, or that too little
 * is left for this text ("You have 12 credits remaining, while 40 are required"), /tts answers one fixed code: 503
 * tts_quota, fallback true. The app then reads with the phone's own voice (AVSpeechSynthesizer). For this long after,
 * /tts answers the same at once, without asking ElevenLabs (and without counting the user's characters).
 */
export const TTS_QUOTA_PAUSE_MS = 10 * 60_000;
export const TTS_QUOTA_MESSAGE = "Uppläsningen med rösten är slut för tillfället.";
const ttsQuota = () => new HttpError(503, "tts_quota", TTS_QUOTA_MESSAGE, { fallback: true });

export function classifyElevenLabs(status: number, body: string): HttpError {
  const b = body.toLowerCase();
  // K124 (D267): was provider_quota; one fixed code the app reads as "use the phone's own voice"
  if (status === 401 && (b.includes("quota") || b.includes("exceeded"))) return ttsQuota();
  if (status === 402 || b.includes("quota_exceeded") || b.includes("credits")) return ttsQuota();
  if (status === 401 || status === 403) {
    return new HttpError(503, "provider_misconfigured", "TTS credentials rejected", {
      fallback: true,
    });
  }
  if (status === 429) {
    return new HttpError(503, "provider_busy", "TTS rate limited", {
      fallback: true,
      retryAfterSec: 5,
    });
  }
  if (status === 400 || status === 422) {
    return new HttpError(502, "provider_error", "TTS rejected the request", { fallback: true });
  }
  return new HttpError(502, "provider_unavailable", "TTS provider unavailable", { fallback: true });
}

export function createTtsHandler(deps: TtsDeps): (req: Request) => Promise<Response> {
  const clock = deps.now ?? Date.now;
  let quotaUntil = 0; // K124: ElevenLabs said its quota is out; until then nothing is sent there
  const doFetch = deps.fetchImpl ?? fetch;
  return async (req) => {
    if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: CORS_HEADERS });
    if (req.method === "GET" && req.headers.get("x-warm") === "1") {
      deps.warm?.();
      return new Response(null, { status: 204 });
    }
    const t0 = performance.now();
    try {
      if (req.method !== "POST") throw new HttpError(405, "method_not_allowed", "Use POST");
      const user = await deps.authenticate(req);
      const raw = await readLimitedJson(req, TTS_LIMITS.bodyBytes) as Record<string, unknown>;
      const text = typeof raw?.text === "string" ? raw.text.trim() : "";
      if (!text) throw new HttpError(400, "invalid_request", "text is required");
      if (text.length > TTS_LIMITS.text) {
        throw new HttpError(413, "payload_too_large", `text exceeds ${TTS_LIMITS.text} characters`);
      }
      // D62: the public demo gets the default voice and model only, short text, and its own daily caps.
      const demo = raw.source === "demo";
      if (demo) {
        const caps = deps.demo ?? DEFAULT_DEMO_CAPS;
        if (text.length > caps.ttsCharsPerRequest) {
          throw new HttpError(
            413,
            "demo_text_too_long",
            `Demon läser högst ${caps.ttsCharsPerRequest} tecken åt gången.`,
          );
        }
        await enforceDemo(
          deps.rateLimiter,
          "tts",
          user.id,
          await networkKey(req),
          caps,
          text.length,
        );
      }
      const language = raw.language === "en" ? "en" : "sv";
      const modelId = demo || raw.model === undefined || raw.model === null
        ? deps.config.modelId
        : typeof raw.model === "string" && raw.model in TTS_MODELS
        ? raw.model
        : null;
      if (modelId === null) throw new HttpError(400, "invalid_request", "unsupported model");
      const weight = TTS_MODELS[modelId] ?? 1;
      const cost = text.length * weight;
      const voiceSettings = demo ? null : parseVoiceSettings(raw.voice_settings);
      const format = !demo && typeof raw.output_format === "string"
        ? raw.output_format
        : "mp3_44100_64";
      if (!OUTPUT_FORMATS.has(format)) {
        throw new HttpError(400, "invalid_request", "unsupported output_format");
      }
      const requested = demo || raw.voice_id === undefined || raw.voice_id === null
        ? null
        : raw.voice_id;
      if (requested !== null) {
        const allowed = typeof requested === "string" && !isRetired(requested) &&
          (deps.config.voices.some((v) => v.id === requested) || requested === deps.config.voiceId);
        if (!allowed) {
          throw new HttpError(
            400,
            "invalid_voice",
            "voice_id is not one of the allowed voices (see GET /voices)",
          );
        }
      }
      const voiceId = (requested as string | null) ?? activeVoiceId(deps.config.voiceId) ??
        deps.config.voices.find((v) => !isRetired(v.id))?.id ?? null;
      if (!voiceId || !VOICE_ID_RE.test(voiceId)) {
        throw new HttpError(503, "provider_unconfigured", "No TTS voice configured", {
          fallback: true,
        });
      }
      // K125 (1): saved audio for this exact request is played as it is: no ElevenLabs call, no characters counted
      const contentType = CONTENT_TYPES[format.split("_")[0]] ?? "application/octet-stream";
      // only mp3: the drill_audio bucket takes audio/mpeg (PCM streams as before and is not saved)
      const cacheKey = deps.cache && !demo && raw.cache === true && format.startsWith("mp3_")
        ? await ttsCacheKey({ text: pronounce(text, language), model: modelId, voiceId, format, language, settings: voiceSettings })
        : null;
      if (cacheKey) {
        // K127 (D282): the same audio as a drill part's file (drill: no settings, mp3_44100_64, language_code sv) is
        // that file, played as it is; no second copy is saved (duplicates merged, nothing deleted, D178)
        const sameAsDrill = !!deps.cache!.getDrill && format === "mp3_44100_64" && !voiceSettings && language === "sv";
        const drillP = sameAsDrill
          ? drillAudioHash(pronounce(text, language), modelId, voiceId).then((h) => deps.cache!.getDrill!(h)).catch(() => null)
          : Promise.resolve(null);
        let lookupTimer: ReturnType<typeof setTimeout> | undefined; // Oscar O110 omtest (6): cleared after the race
        // D335 (cache first): the saved file answers as soon as it is found, without waiting for the drill lookup; a
        // miss answers when both lookups have said no; only a lookup slower than the cap counts as a miss (logged)
        const lookupMs = deps.cacheLookupMs ?? TTS_CACHE_LOOKUP_MS;
        const l0 = performance.now();
        const ownP = deps.cache!.get(cacheKey, format).catch(() => null);
        type Found = [Uint8Array | null, Uint8Array | null];
        const [own, drill] = await Promise.race<Found>([
          ownP.then((o): Found | Promise<Found> => o && o.byteLength ? [o, null] : drillP.then((d): Found => [null, d])),
          new Promise<Found>((r) => {
            lookupTimer = setTimeout(() => {
              console.warn("tts_cache_slow", JSON.stringify({ lookup_ms: lookupMs, drill: sameAsDrill }));
              r([null, null]);
            }, lookupMs);
          }),
        ]).finally(() => clearTimeout(lookupTimer));
        const lookupTook = Math.round(performance.now() - l0);
        if (lookupTook > 1000) console.log("tts_cache_lookup", JSON.stringify({ lookup_ms: lookupTook, hit: !!(own || drill) }));
        const hit = own && own.byteLength ? own : drill && drill.byteLength ? drill : null;
        const how = own && own.byteLength ? "hit" : "hit-drill";
        if (hit && hit.byteLength) {
          await Promise.resolve(deps.recordUsage({
            user_id: user.id, endpoint: "tts", language, provider: "cache", model: modelId, chars: 0,
            total_ms: Math.round(performance.now() - t0), status: "cached",
          })).catch(() => {});
          return new Response(new Uint8Array(hit), {
            status: 200,
            headers: { "content-type": contentType, "cache-control": "no-store", "x-audio-format": format, "x-tts-model": modelId, "x-tts-cache": how, ...CORS_HEADERS },
          });
        }
      }
      if (!deps.apiKey) {
        throw new HttpError(503, "provider_unconfigured", "TTS not configured", { fallback: true });
      }
      // K124: within the pause after ElevenLabs' quota no: the same answer at once, nothing counted or sent
      if (clock() < quotaUntil) throw ttsQuota();

      // A156 (D249): a spoken answer from the web beta counts against the web's daily credits (the demo has its own)
      if (!demo) {
        const wc = await webCredits(deps.rateLimiter, cost);
        if (!wc.allowed) {
          throw new HttpError(429, "web_daily_cap", "Webbetan har gjort sitt ljud för i dag. Försök igen i morgon, eller använd appen.", {
            fallback: true,
            retryAfterSec: wc.retryAfterSec,
          });
        }
      }
      // Local guard first (0 ms), then the shared character budget IN PARALLEL with the ElevenLabs
      // request: the audio response is only released once the budget check has passed, so a denied
      // request never returns audio (it costs at most the aborted upstream start).
      if (deps.localLimiter) {
        const lr = await deps.localLimiter.check(
          `tts:u:${user.id}:m`,
          deps.config.limits.perMinute,
          60,
          cost,
        );
        if (!lr.allowed) {
          throw new HttpError(429, "rate_limited", "TTS budget reached", {
            fallback: true,
            retryAfterSec: lr.retryAfterSec,
          });
        }
      }
      const ac = new AbortController();
      req.signal.addEventListener("abort", () => ac.abort());
      // D79: the app's characters are also capped per network (the demo has its own caps above).
      const ttsExtra = demo ? [] : appChecks("tts", await networkKey(req), user, {
        networkPerDay: deps.config.networkCharsPerDay ?? DEFAULT_TTS_CONFIG.networkCharsPerDay!,
        newUserAgeSec: 0,
        newUserPerHour: 0,
      });
      const countedAt = Date.now(); // K124: the windows the characters were counted in (given back on a failure)
      const limitsP = enforceLimits(
        deps.rateLimiter,
        "tts",
        user.id,
        deps.config.limits,
        cost,
        ttsExtra,
      );
      const callUpstream = (zr: boolean, model = modelId, signal = ac.signal) =>
        doFetch(
          `${
            deps.config.baseUrl ?? "https://api.elevenlabs.io"
          }/v1/text-to-speech/${voiceId}/stream?output_format=${format}${
            zr ? "&enable_logging=false" : ""
          }`,
          {
            method: "POST",
            headers: {
              "xi-api-key": deps.apiKey!,
              "content-type": "application/json",
              accept: "audio/*",
            },
            body: JSON.stringify({
              text: pronounce(text, language),
              model_id: model,
              language_code: language,
              ...(voiceSettings ? { voice_settings: voiceSettings } : {}),
            }),
            signal,
          },
        );
      const usedZr = zeroRetention;
      // K14 + D328 (Oscar L2): the same text goes once to the fallback model only when the first call cannot have been
      // billed: a 5xx, a 400/422 (ElevenLabs refused it) or a network error before the first byte. A slow start is
      // NOT a reason any more (the first call may already be billed): it waits for the default model, at most 60 s.
      // Quota and key errors are passed on as they are.
      const fallbackId = deps.config.fallbackModelId && deps.config.fallbackModelId !== modelId &&
          (demo || raw.model === undefined || raw.model === null)
        ? deps.config.fallbackModelId
        : null;
      let usedModel = modelId;
      const attempt = async (): Promise<Response> => {
        const one = new AbortController();
        const signal = AbortSignal.any([ac.signal, one.signal]);
        let timer: ReturnType<typeof setTimeout> | undefined;
        const timeout = new Promise<"timeout">((r) => {
          timer = setTimeout(() => r("timeout"), 60_000);
        });
        let first: Response | "timeout" | Error;
        try {
          first = await Promise.race([callUpstream(usedZr, modelId, signal), timeout]);
        } catch (e) {
          first = e instanceof Error ? e : new Error(String(e));
        } finally {
          clearTimeout(timer);
        }
        if (first === "timeout") {
          one.abort();
          throw new Error("timeout");
        }
        const retry = !!fallbackId && !ac.signal.aborted && (
          first instanceof Error || first.status >= 500 || first.status === 400 || first.status === 422
        );
        if (!retry) {
          if (first instanceof Error) throw first;
          return first;
        }
        if (first instanceof Response) {
          const peek = await first.clone().text().catch(() => "");
          if (first.status < 500 && /logging|retention/i.test(peek)) return first; // D48 path below
          first.body?.cancel().catch(() => {});
        }
        const why = first instanceof Error ? "network" : `http_${first.status}`;
        console.warn("tts_fallback", JSON.stringify({ model: modelId, fallback: fallbackId, why }));
        usedModel = fallbackId!;
        return callUpstream(usedZr, fallbackId!, ac.signal);
      };
      // D328 (Oscar L2): the budget is decided BEFORE ElevenLabs is asked, so a request over it never reaches (or is
      // billed by) ElevenLabs. Costs the database round trip (tens of ms) before the first byte.
      const rl = await limitsP;
      if (!rl.allowed) {
        throw new HttpError(429, "rate_limited", "TTS budget reached", {
          fallback: true,
          retryAfterSec: rl.retryAfterSec,
        });
      }

      let upstream: Response;
      try {
        upstream = await attempt();
      } catch (e) {
        logProviderFailure("elevenlabs", null, e, deps.apiKey);
        throw new HttpError(502, "provider_unavailable", "TTS provider unreachable", {
          fallback: true,
        });
      }
      if (!upstream.ok && usedZr && upstream.status >= 400 && upstream.status < 500) {
        const peek = await upstream.text().catch(() => "");
        if (/logging|retention/i.test(peek)) {
          zeroRetention = false; // the plan rejects it: continue without, silently
          upstream = await callUpstream(false, usedModel);
        } else {
          upstream = new Response(peek, { status: upstream.status });
        }
      }
      if (!upstream.ok) {
        const body = await upstream.text().catch(() => "");
        const err = classifyElevenLabs(upstream.status, body);
        if (err.code === "provider_unavailable") logProviderFailure("elevenlabs", upstream.status, body, deps.apiKey);
        if (err.code === "tts_quota") {
          quotaUntil = clock() + TTS_QUOTA_PAUSE_MS;
          console.warn("tts_quota", JSON.stringify({ status: upstream.status, pause_ms: TTS_QUOTA_PAUSE_MS }));
        }
        // K124: no audio was made, so the user's characters are given back (the global window keeps its count)
        await deps.rateLimiter.release?.(userWindows("tts", user.id), cost, countedAt).catch(() => {});
        await Promise.resolve(deps.recordUsage(rec(err.code))).catch(() => {});
        throw err;
      }
      await Promise.resolve(deps.recordUsage(rec("ok"))).catch(() => {});
      // K125 (1): a new file is saved while it streams (only when complete; the fallback model's audio is not this key)
      let body = upstream.body;
      if (cacheKey && body && usedModel === modelId) {
        const [toClient, toStore] = body.tee();
        body = toClient;
        const save = (async () => {
          const buf = new Uint8Array(await new Response(toStore).arrayBuffer());
          if (buf.byteLength > 0 && buf.byteLength <= TTS_CACHE_MAX_BYTES) await deps.cache!.put(cacheKey, buf, format, contentType);
        })().catch((e) => console.warn("tts_cache_put", e instanceof Error ? e.message.slice(0, 80) : String(e)));
        (deps.waitUntil ?? platformWaitUntil)(save);
      }
      return new Response(body, {
        status: 200,
        headers: {
          ...(cacheKey ? { "x-tts-cache": "miss" } : {}),
          "content-type": contentType,
          "cache-control": "no-store",
          "x-audio-format": format,
          "x-tts-model": usedModel,
          ...CORS_HEADERS,
        },
      });

      function rec(status: string) {
        return {
          user_id: user.id,
          endpoint: "tts",
          language,
          provider: "elevenlabs",
          model: usedModel,
          chars: text.length,
          total_ms: Math.round(performance.now() - t0),
          status,
        };
      }
    } catch (e) {
      return errorResponse(toHttpError(e));
    }
  };
}

