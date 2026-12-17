// The in-memory world of the drill tests (database, storage and voice), shared by handler_test.ts and the D335 tests.
// Invented text only; no network.
import { MemoryRateLimiter } from "../_shared/ratelimit.ts";
import { TEST_VOICE_ID } from "../_shared/testmode.ts";
import { type AudioRow, createDrillHandler, type DrillRow, type ItemRow, type PublicationRow, type SchoolRow, type ShareRow } from "./handler.ts";

export function world(opts: { background?: (p: Promise<unknown>) => void; perDay?: number; noSynth?: boolean; credits?: number; busy?: number; outOfCredits?: boolean; styler?: (t: string, s: string) => Promise<string | null>; catalog?: { voice_id: string; name: string; language?: string | null }[]; picker?: (s: string, v: { voice_id: string }[]) => Promise<{ voice_id: string; reason: string } | null>; uploadFails?: number; finishFails?: number; delayMs?: (text: string) => number; realSleep?: boolean; splitFirst?: boolean | "admins" } = {}) {
  const contexts: { text: string; previous: string | null; next: string | null }[] = []; // D341: what ElevenLabs got around a seam
  let uploadFails = opts.uploadFails ?? 0; // D335: storage or database errors after ElevenLabs made the file
  let finishFails = opts.finishFails ?? 0;
  const doneOrder: string[] = []; // D335: the texts in the order their files were made
  let busy = opts.busy ?? 0;
  let out = !!opts.outOfCredits; // K78: credits can come back
  const quota = new Map<string, number>();
  const started: string[] = [];
  const admins = new Set<string>(); // K93: credit_admins
  const credits = new Set<string>(); // K61 (D177): "user|question key" counted in /help try
  const models: string[] = [];
  const drills = new Map<string, DrillRow>();
  const items = new Map<string, ItemRow & { id: string }>();
  const audio = new Map<string, AudioRow>();
  const shares = new Map<string, ShareRow>();
  const schools = new Map<string, SchoolRow>([
    ["11111111", { code: "11111111", name: "Påhittade skolan", locality: "Nyköping", status: "AKTIV" }],
    ["22222222", { code: "22222222", name: "Andra skolan", locality: "Umeå", status: "AKTIV" }],
    ["33333333", { code: "33333333", name: "Nedlagda skolan", locality: "Umeå", status: "UPPHORT" }],
  ]);
  const pubs = new Map<string, PublicationRow>();
  const reports = new Map<string, Set<string>>();
  const uploads: string[] = [];
  const spoken: string[] = [];
  const db = {
    drill: (id: string) => Promise.resolve(drills.get(id) ?? null),
    drills: (u: string) => Promise.resolve([...drills.values()].filter((d) => d.user_id === u)),
    drillByClient: (u: string, c: string) => Promise.resolve([...drills.values()].find((d) => d.user_id === u && d.client_id === c) ?? null),
    saveDrill: (row: DrillRow) => {
      // K88: the unique index (user_id, client_id)
      if (row.client_id && [...drills.values()].some((d) => d.id !== row.id && d.user_id === row.user_id && d.client_id === row.client_id)) {
        return Promise.reject(new Error("upsert drills failed: HTTP 409"));
      }
      drills.set(row.id, { ...row, created_at: drills.get(row.id)?.created_at ?? "t", updated_at: "t" });
      return Promise.resolve();
    },
    items: (ids: string[]) => Promise.resolve([...items.values()].filter((i) => ids.includes(i.drill_id))),
    replaceItems: (drillId: string, keep: string[], rows: ItemRow[]) => {
      for (const [k, v] of items) if (v.drill_id === drillId && !keep.includes(k)) items.delete(k);
      for (const r of rows) {
        const id = r.id ?? crypto.randomUUID();
        items.set(id, { ...r, id });
      }
      return Promise.resolve();
    },
    deleteDrill: (id: string) => {
      drills.delete(id);
      for (const [k, v] of items) if (v.drill_id === id) items.delete(k);
      return Promise.resolve();
    },
    audio: (hs: string[]) => Promise.resolve(hs.map((h) => audio.get(h)).filter((a): a is AudioRow => !!a)),
    referenced: (hs: string[]) => Promise.resolve(hs.filter((h) => [...items.values()].some((i) => i.question_hash === h || i.long_hash === h))),
    enqueue: (rows: AudioRow[]) => {
      const keys = new Set(rows.map((r) => Object.keys(r).sort().join(",")));
      if (keys.size > 1) throw new Error("bulk insert rows must have the same keys (PostgREST)");
      for (const r of rows) if (!audio.has(r.hash)) audio.set(r.hash, { ...r, attempts: 0 });
      return Promise.resolve();
    },
    claim: (n: number) => {
      const out = [...audio.values()].filter((a) => a.status === "pending").sort((a, b) => (a.seq ?? 0) - (b.seq ?? 0)).slice(0, n);
      for (const a of out) {
        a.status = "working";
        a.attempts = (a.attempts ?? 0) + 1;
      }
      return Promise.resolve(out.map((a) => ({ ...a })));
    },
    finish: (h: string, patch: Partial<AudioRow>) => {
      if (patch.status === "done" && finishFails > 0) {
        finishFails--;
        return Promise.reject(new Error("upsert drill_audio_files failed: HTTP 503"));
      }
      if (patch.status === "done") doneOrder.push(audio.get(h)!.text);
      Object.assign(audio.get(h)!, patch);
      return Promise.resolve();
    },
    shareOf: (id: string) => Promise.resolve([...shares.values()].find((x) => x.drill_id === id && !x.revoked_at) ?? null),
    shareByCode: (c: string) => Promise.resolve(shares.get(c) ?? null),
    createShare: (row: ShareRow) => {
      shares.set(row.code, { ...row });
      return Promise.resolve();
    },
    revokeShares: (id: string) => {
      let n = 0;
      for (const x of shares.values()) if (x.drill_id === id && !x.revoked_at) (x.revoked_at = "t", n++);
      return Promise.resolve(n);
    },
    countImport: () => Promise.resolve(),
    schools: (q: string, n: number) => Promise.resolve([...schools.values()].filter((x) => x.status === "AKTIV" && x.name.toLowerCase().includes(q.toLowerCase())).slice(0, n)),
    school: (c: string) => Promise.resolve(schools.get(c) ?? null),
    publicationOf: (id: string) => Promise.resolve([...pubs.values()].find((x) => x.drill_id === id) ?? null),
    publication: (id: string) => Promise.resolve(pubs.get(id) ?? null),
    savePublication: (row: PublicationRow) => {
      pubs.set(row.id, { hidden: false, reports: 0, imports: 0, plays: 0, ...pubs.get(row.id), ...row });
      return Promise.resolve();
    },
    deletePublication: (id: string) => {
      for (const [k, v] of pubs) if (v.drill_id === id) pubs.delete(k);
      return Promise.resolve();
    },
    searchPublications: (f: { school?: string; subject?: string }) =>
      Promise.resolve([...pubs.values()].filter((x) => !x.hidden && (!f.school || x.school_code === f.school) && (!f.subject || x.subject.toLowerCase().includes(f.subject.toLowerCase())))),
    report: (id: string, u: string) => {
      const set = reports.get(id) ?? new Set<string>();
      set.add(u);
      reports.set(id, set);
      const pb = pubs.get(id)!;
      pb.reports = set.size;
      pb.hidden = pb.hidden || set.size >= 3;
      return Promise.resolve({ reports: pb.reports, hidden: pb.hidden! });
    },
    bump: (id: string, field: "imports" | "plays") => {
      const pb = pubs.get(id)!;
      pb[field] = (pb[field] ?? 0) + 1;
      return Promise.resolve();
    },
    pending: () => Promise.resolve([...audio.values()].some((a) => a.status === "pending" || a.status === "working")),
    requeue: (hs: string[]) => {
      for (const h of hs) {
        const a = audio.get(h);
        if (a?.status === "failed") Object.assign(a, { status: "pending", attempts: 0 });
      }
      return Promise.resolve();
    },
    // K78 (D200)
    refundQuota: (u: string, n: number) => {
      quota.set(u, Math.max(0, (quota.get(u) ?? 0) - n));
      return Promise.resolve();
    },
    recentUnavailable: (since: string, tag: string | null) =>
      Promise.resolve([...audio.values()].some((a) => a.status === "failed" && (a.error ?? "").startsWith(tag ? `audio_unavailable: test ${tag} ` : "audio_unavailable") &&
        (a.voice_id === TEST_VOICE_ID) === !!tag && (a.done_at ?? "") >= since)),
    setRefunded: (id: string, n: number) => {
      drills.get(id)!.refunded_chars = n;
      return Promise.resolve();
    },
    useQuota: (u: string, n: number) => {
      const used = quota.get(u) ?? 0, lim = opts.credits ?? 1_000_000; // K90 (D213): credits = characters
      if (admins.has(u)) return Promise.resolve({ ok: true, used, lim: used + 1_000_000, unlimited: true }); // K93 (as index.ts)
      if (n > 0 && used + n > lim) return Promise.resolve({ ok: false, used, lim });
      quota.set(u, used + n);
      return Promise.resolve({ ok: true, used: used + n, lim });
    },
    setHidden: (id: string, hidden: boolean) => {
      pubs.get(id)!.hidden = hidden;
      return Promise.resolve();
    },
    settings: () => Promise.resolve({ length_normal_max: 100, length_longer_max: 200 }),
    voiceAllowed: (id: string) => Promise.resolve(id === "CatalogVoice01" || (opts.catalog ?? []).some((v) => v.voice_id === id)), // K96
    catalogVoices: () => Promise.resolve(opts.catalog ?? []), // K99
    tryCredits: (u: string, keys: string[]) => Promise.resolve(keys.filter((k) => credits.has(`${u}|${k}`))),
    dropTryCredits: (u: string, keys: string[]) => {
      for (const k of keys) credits.delete(`${u}|${k}`);
      return Promise.resolve();
    },
  };
  const limiter = new MemoryRateLimiter(); // one per world, like the real database
  const logged: { mode: string; persona: string; question: string; answer: string }[] = []; // K77
  const h = (user: string, owner = false) =>
    createDrillHandler({
      authenticate: () => Promise.resolve(owner ? { id: user, isAnonymous: false, email: "owner@example.com", amr: ["otp"] } : { id: user, isAnonymous: true }),
      ownerEmails: ["owner@example.com"],
      styler: opts.styler,
      ...(opts.background ? { background: opts.background } : {}),
      onStarted: (u: string) => (started.push(u), Promise.resolve()),
      voicePicker: opts.picker,
      analysis: (r) => {
        logged.push(...r);
        return Promise.resolve();
      },
      now: () => Date.parse("2026-11-13T12:00:00Z"),
      ...(opts.splitFirst ? { splitFirst: opts.splitFirst } : {}),
      sleep: opts.realSleep ? (ms: number) => new Promise<void>((r) => setTimeout(r, Math.min(ms, 20))) : () => Promise.resolve(),
      rateLimiter: limiter,
      db,
      storage: {
        upload: (p) => {
          if (uploadFails > 0) {
            uploadFails--;
            return Promise.reject(new Error("storage upload failed: HTTP 503"));
          }
          uploads.push(p);
          return Promise.resolve();
        },
        sign: (ps) => Promise.resolve(Object.fromEntries(ps.map((p) => [p, `https://signed/${p}`]))),
      },
      synth: opts.noSynth ? null : {
        speak: (text, model, _voice, ctx) => {
          if (ctx) contexts.push({ text, previous: ctx.previous ?? null, next: ctx.next ?? null });
          if (out) return Promise.reject(new Error('elevenlabs 401: {"detail":{"code":"quota_exceeded"}}'));
          if (busy > 0) {
            busy--;
            return Promise.reject(new Error("elevenlabs 429: concurrent_limit_exceeded"));
          }
          spoken.push(text);
          models.push(model);
          const made = {
            credits: Math.round(text.length * 0.4),
            audio: new Uint8Array(text.length),
            starts: [...text].map((_, i) => i * 0.05),
            ends: [...text].map((_, i) => (i + 1) * 0.05),
          };
          // 0.05 s per character; D335: a real wait when the test asks for one
          const ms = opts.delayMs?.(text) ?? 0;
          return ms > 0 ? new Promise((r) => setTimeout(() => r(made), ms)) : Promise.resolve(made);
        },
      },
      model: "eleven_multilingual_v2",
      voiceId: "VoiceDefault12345",
      usdPer1kChars: 0.08,
      charLimits: { perMinute: 1e9, perDay: opts.perDay ?? 1e9, globalPerDay: 1e9 },
    });
  return { h, limiter, doneOrder, contexts, started, admins, drills, items, audio, uploads, spoken, shares, pubs, quota, credits, models, logged, setBusy: (n: number) => (busy = n), setOut: (v: boolean) => (out = v) };
}
