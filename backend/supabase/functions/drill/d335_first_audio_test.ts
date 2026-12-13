// D335: the server's part of "Spela -> first sound" for a long text. A file ElevenLabs already made is never made again
// (a storage or database hiccup after the call no longer re-bills it), the queue refills a slot as soon as one file is
// done (the rest arrives while the first part plays), status can wait for the next file instead of the app's 3 s poll,
// and every file logs its wait and making times. Fake ElevenLabs only (D180): no network, 0 real calls.
import { assert, assertEquals } from "jsr:@std/assert@1.0.8";
import { world } from "./testworld.ts";

const post = (b: unknown) => new Request("http://x/drill", { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(b) });
const LONG = "Det här är en lång första mening om hur cellen tar upp näring och gör energi av den. ".repeat(12).trim();
const PARTS = [
  { kind: "para", text: LONG },
  { kind: "para", text: "Andra stycket är kort." },
  { kind: "para", text: "Tredje stycket är också kort." },
  { kind: "para", text: "Fjärde stycket kommer sist." },
  { kind: "para", text: "Femte stycket avslutar." },
];

/** Captures console.log/warn/error lines while fn runs. */
async function capture<T>(fn: () => Promise<T>): Promise<{ out: T; lines: string[] }> {
  const lines: string[] = [];
  const orig = { log: console.log, warn: console.warn, error: console.error };
  const grab = (...a: unknown[]) => void lines.push(a.map((x) => typeof x === "string" ? x : JSON.stringify(x)).join(" "));
  console.log = grab;
  console.warn = grab;
  console.error = grab;
  try {
    return { out: await fn(), lines };
  } finally {
    Object.assign(console, orig);
  }
}

Deno.test("D335: a storage upload that fails once after ElevenLabs made the file is retried; the text is spoken once", async () => {
  const w = world({ credits: 5000, uploadFails: 1 });
  const s = await (await w.h("u1")(post({ action: "save", start: true, drill: { kind: "text", said: true }, items: PARTS.slice(0, 1) }))).json();
  assertEquals(new Set(w.spoken).size, w.spoken.length, "each file made once, not twice");
  assertEquals(s.items[0].audio.text.status, "done");
  assertEquals(w.uploads.length, w.spoken.length);
});

Deno.test("D335: a database write that fails once after the file was made and stored is retried; nothing is made again", async () => {
  const w = world({ credits: 5000, finishFails: 1 });
  const s = await (await w.h("u1")(post({ action: "save", start: true, drill: { kind: "text", said: true }, items: PARTS.slice(0, 1) }))).json();
  assertEquals([new Set(w.spoken).size === w.spoken.length, s.items[0].audio.text.status], [true, "done"]);
});

Deno.test("D335: the queue refills a slot as soon as a file is done: later parts do not wait for the long first part", async () => {
  const bg: Promise<unknown>[] = [];
  const w = world({ credits: 5000, background: (p) => void bg.push(p), delayMs: (t) => t === LONG ? 150 : 10, realSleep: true });
  await (await w.h("u1")(post({ action: "save", start: true, drill: { kind: "text", said: true }, items: PARTS }))).json();
  await Promise.all(bg);
  for (const p of PARTS) assert(w.doneOrder.includes(p.text));
  // with a batch of three the fourth and fifth parts waited for the long first one; with a pool they are done before it
  assert(w.doneOrder.indexOf(PARTS[3].text) < w.doneOrder.indexOf(LONG), w.doneOrder.join(" | "));
  assert(w.doneOrder.indexOf(PARTS[4].text) < w.doneOrder.indexOf(LONG), w.doneOrder.join(" | "));
  assertEquals(new Set(w.spoken).size, w.spoken.length, "each file made once");
});

Deno.test("D335: status with wait_ms answers as soon as a new file is done instead of at once", async () => {
  const bg: Promise<unknown>[] = [];
  const w = world({ credits: 5000, background: (p) => void bg.push(p), delayMs: () => 80, realSleep: true });
  const s = await (await w.h("u1")(post({ action: "save", start: true, drill: { kind: "text", said: true }, items: PARTS.slice(0, 2) }))).json();
  assertEquals(s.audio.done, 0);
  const t0 = performance.now();
  const r = await (await w.h("u1")(post({ action: "status", id: s.drill.id, wait_ms: 3000 }))).json();
  const ms = performance.now() - t0;
  assert(r.audio.done >= 1, `waited for a file: ${JSON.stringify(r.audio)}`);
  assert(ms < 2000, `answered when the file was done, not at the end of the wait (${Math.round(ms)} ms)`);
  await Promise.all(bg);
});

Deno.test("D335: status without wait_ms answers at once (the app's 3 s poll is unchanged)", async () => {
  const bg: Promise<unknown>[] = [];
  const w = world({ credits: 5000, background: (p) => void bg.push(p), delayMs: () => 80, realSleep: true });
  const s = await (await w.h("u1")(post({ action: "save", start: true, drill: { kind: "text", said: true }, items: PARTS.slice(0, 1) }))).json();
  const r = await (await w.h("u1")(post({ action: "status", id: s.drill.id }))).json();
  assertEquals(r.audio.done, 0);
  await Promise.all(bg);
});

Deno.test("D335: wait_ms on a drill whose files are all done answers at once; nothing is made again", async () => {
  const w = world({ credits: 5000, realSleep: true });
  const s = await (await w.h("u1")(post({ action: "save", start: true, drill: { kind: "text", said: true }, items: PARTS }))).json();
  const n = w.spoken.length;
  const t0 = performance.now();
  const r = await (await w.h("u1")(post({ action: "status", id: s.drill.id, wait_ms: 8000 }))).json();
  assert(performance.now() - t0 < 500);
  assertEquals([r.audio.done, r.audio.total, w.spoken.length], [5, 5, n]);
});

Deno.test("D335: a text that already has audio is never made again: status, a resave, a restart, another account", async () => {
  const w = world({ credits: 5000 });
  const s = await (await w.h("u1")(post({ action: "save", start: true, drill: { kind: "text", said: true }, items: PARTS }))).json();
  const n = w.spoken.length;
  assertEquals(s.audio.done, 5);
  await w.h("u1")(post({ action: "status", id: s.drill.id }));
  await w.h("u1")(post({ action: "status", id: s.drill.id, wait_ms: 2000 }));
  await w.h("u1")(post({ action: "save", drill: { id: s.drill.id, kind: "text" }, items: PARTS }));
  await w.h("u1")(post({ action: "start", id: s.drill.id }));
  const other = await (await w.h("u2")(post({ action: "save", start: true, drill: { kind: "text", said: true }, items: PARTS }))).json();
  assertEquals([other.audio.done, other.cost], [5, 0]);
  assertEquals(w.spoken.length, n, "no part was made twice");
});

Deno.test("D335: every made file logs its queue wait, ElevenLabs time and storing time (no text in the log)", async () => {
  const w = world({ credits: 5000 });
  const { lines } = await capture(() => w.h("u1")(post({ action: "save", start: true, drill: { kind: "text", said: true }, items: PARTS.slice(0, 2) })));
  const t = lines.filter((l) => l.startsWith("drill_audio_timing"));
  assertEquals(t.length, w.spoken.length, lines.join("\n"));
  assert(t.length >= 2);
  const j = JSON.parse(t[0].slice("drill_audio_timing ".length));
  for (const k of ["hash", "seq", "chars", "wait_ms", "speak_ms", "store_ms"]) assert(k in j, `${k} in ${t[0]}`);
  assert(!t.join(" ").includes("cellen"), "no text in the log");
});

Deno.test("D335: save start:true with wait_ms answers with the first part done, so the app can play it without a status call", async () => {
  const bg: Promise<unknown>[] = [];
  const w = world({ credits: 5000, background: (p) => void bg.push(p), delayMs: (t) => t === LONG ? 60 : 400, realSleep: true });
  const t0 = performance.now();
  const s = await (await w.h("u1")(post({ action: "save", start: true, wait_ms: 3000, drill: { kind: "text", said: true }, items: PARTS.slice(0, 2) }))).json();
  assertEquals(s.items[0].audio.text.status, "done", "the first part is in the answer");
  assertEquals(typeof s.items[0].audio.text.url, "string", "with its signed link");
  assert(performance.now() - t0 < 2000, "did not wait for every part");
  // without wait_ms the answer comes at once, as before (K100)
  const p = await (await w.h("u2")(post({ action: "save", start: true, drill: { kind: "text", said: true }, items: [{ kind: "para", text: "En helt annan text som ingen har." }] }))).json();
  assertEquals(p.items[0].audio.text.status, "pending");
  await Promise.all(bg);
});
