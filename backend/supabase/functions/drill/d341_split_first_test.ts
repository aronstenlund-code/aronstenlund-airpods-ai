// D341: the first long paragraph of a text as two parts (its first sentences, then the rest), so the first sound comes
// after a short file. Only with `split_first` in the save and DRILL_SPLIT_FIRST on (off until Aron has listened to the
// seam), never when the whole paragraph already has audio, and the second part says `continues` (one paragraph).
// ElevenLabs gets the text around the seam (previous_text/next_text). Fake ElevenLabs only (D180): 0 real calls.
import { assert, assertEquals } from "jsr:@std/assert@1.0.8";
import { sentences } from "../exam/read.ts";
import { stitchFields } from "./handler.ts";
import { SPLIT_FIRST, splitFirst } from "./text.ts";
import { world } from "./testworld.ts";

const post = (b: unknown) => new Request("http://x/drill", { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(b) });
const PARA = "Fotosyntesen sker i växternas blad och kräver ljus från solen. Klorofyllet i bladen fångar ljuset och omvandlar " +
  "energin. Koldioxid tas upp genom små öppningar i bladets undersida. Vatten kommer från rötterna och leds upp genom " +
  "stammen. Av detta bildas glukos som växten använder som energi och byggmaterial. Syre släpps ut som en restprodukt till luften omkring.";
const TEXT = [{ kind: "para", text: PARA }, { kind: "para", text: "Andra stycket är kort." }];
type Item = { id: string; position: number; text: string; part: string; sentences: string[]; continues?: boolean; audio: { text: { status: string; sentences?: number[][] } } };

Deno.test("D341: splitFirst cuts after whole sentences of 60-220 characters; the two parts' sentences are the paragraph's", () => {
  assert(PARA.length >= SPLIT_FIRST.min);
  const sp = splitFirst(PARA, "para")!;
  assert(sp, "split");
  assertEquals(sp.head, "Fotosyntesen sker i växternas blad och kräver ljus från solen.");
  assert(sp.head.length >= SPLIT_FIRST.headMin && sp.head.length <= SPLIT_FIRST.headMax);
  assertEquals([...sentences(sp.head), ...sentences(sp.rest)], sentences(PARA));
  assertEquals(`${sp.head} ${sp.rest}`, PARA, "no character lost or added");
  // short sentences are taken together until 60 characters
  const short = "Ja. Nej. Kanske det. " + PARA;
  const s2 = splitFirst(short, "para")!;
  assert(s2.head.length >= 60 && s2.head.startsWith("Ja. Nej. Kanske det."), s2.head);
});

Deno.test("D341: no split for a short paragraph, a heading, or a first sentence over 220 characters", () => {
  assertEquals(splitFirst("Kort stycke. Bara två meningar.", "para"), null);
  assertEquals(splitFirst(PARA, "heading"), null);
  const long = "Den här första meningen är mycket lång " + "och den fortsätter ".repeat(12) + "ända tills den tar slut. " + PARA;
  assertEquals(splitFirst(long, "para"), null);
});

Deno.test("D341: with the flag off (as in production now) split_first changes nothing", async () => {
  const w = world({ credits: 5000 });
  const s = await (await w.h("u1")(post({ action: "save", start: true, split_first: true, drill: { kind: "text", said: true }, items: TEXT }))).json();
  assertEquals(s.items.length, 2);
  assertEquals(s.items.map((i: Item) => i.continues ?? false), [false, false]);
  assertEquals(s.items[0].text, PARA);
});

Deno.test("D341: with the flag on but without split_first in the save, nothing is split", async () => {
  const w = world({ credits: 5000, splitFirst: true });
  const s = await (await w.h("u1")(post({ action: "save", start: true, drill: { kind: "text", said: true }, items: TEXT }))).json();
  assertEquals(s.items.length, 2);
  assertEquals(w.contexts.length, 0);
});

Deno.test("D341: split_first gives two parts, the second continues the first; positions, sentences and times follow", async () => {
  const w = world({ credits: 5000, splitFirst: true });
  const s = await (await w.h("u1")(post({ action: "save", start: true, split_first: true, drill: { kind: "text", said: true }, items: TEXT }))).json();
  const it = s.items as Item[];
  assertEquals(it.length, 3);
  assertEquals(it.map((i) => i.position), [0, 1, 2]);
  assertEquals(it.map((i) => i.continues ?? false), [false, true, false]);
  assertEquals(it[0].text, splitFirst(PARA, "para")!.head);
  assertEquals(`${it[0].text} ${it[1].text}`, PARA);
  assertEquals([...it[0].sentences, ...it[1].sentences], sentences(PARA), "the paragraph's sentences, split between the two");
  for (const i of it) {
    assertEquals(i.audio.text.status, "done");
    assertEquals(i.audio.text.sentences!.length, i.sentences.length, "a time for every sentence of the part");
  }
  // the short first file is made first (queue order)
  assert(w.spoken.indexOf(w.spoken.find((t) => t.startsWith("Fotosyntesen"))!) <= w.spoken.findIndex((t) => t.startsWith("Klorofyllet")));
  // the stored rows say it too
  const rows = [...w.items.values()].sort((a, b) => a.position - b.position);
  assertEquals(rows.map((r) => !!r.continues), [false, true, false]);
});

Deno.test("D341: the split costs no more ElevenLabs characters than the whole paragraph", async () => {
  const whole = world({ credits: 5000 });
  await whole.h("u1")(post({ action: "save", start: true, drill: { kind: "text", said: true }, items: [TEXT[0]] }));
  const split = world({ credits: 5000, splitFirst: true });
  const s = await (await split.h("u1")(post({ action: "save", start: true, split_first: true, drill: { kind: "text", said: true }, items: [TEXT[0]] }))).json();
  assertEquals(s.items.length, 2);
  const chars = (xs: string[]) => xs.reduce((n, t) => n + t.length, 0);
  assert(chars(split.spoken) <= chars(whole.spoken), `${chars(split.spoken)} <= ${chars(whole.spoken)}`);
  assertEquals(s.cost, PARA.length - 1, "the shown characters (the space at the seam is not shown)");
});

Deno.test("D341: ElevenLabs gets the text after the seam for the first file and the text before it for the second", async () => {
  const w = world({ credits: 5000, splitFirst: true });
  await w.h("u1")(post({ action: "save", start: true, split_first: true, drill: { kind: "text", said: true }, items: TEXT }));
  assertEquals(w.contexts.length, 2, JSON.stringify(w.contexts));
  const head = w.contexts.find((c) => c.text.startsWith("Fotosyntesen"))!;
  const rest = w.contexts.find((c) => c.text.startsWith("Klorofyllet"))!;
  assertEquals(head.previous, null);
  assert(head.next!.startsWith("Klorofyllet i bladen fångar ljuset") && head.next!.length <= SPLIT_FIRST.contextMax, head.next!);
  assertEquals(rest.previous, head.text, "the whole first file as the text before");
  assertEquals(rest.next, null);
  // the other paragraph gets none
  assert(!w.contexts.some((c) => c.text.startsWith("Andra")));
});

Deno.test("D341: never split when the whole paragraph already has audio (any account): played as it is, 0 new characters", async () => {
  const w = world({ credits: 5000, splitFirst: true });
  await w.h("u2")(post({ action: "save", start: true, drill: { kind: "text", said: true }, items: [TEXT[0]] }));
  const n = w.spoken.length;
  const s = await (await w.h("u1")(post({ action: "save", start: true, split_first: true, drill: { kind: "text", said: true }, items: TEXT }))).json();
  assertEquals(s.items.length, 2, "not split");
  assertEquals(s.items[0].text, PARA);
  assertEquals(w.spoken.length, n + 1, "only the new short paragraph is made");
});

Deno.test("D341: a resave as sent back (two parts) or joined with split_first keeps the same files and ids; nothing made again", async () => {
  const w = world({ credits: 5000, splitFirst: true });
  const s = await (await w.h("u1")(post({ action: "save", start: true, split_first: true, drill: { kind: "text", said: true }, items: TEXT }))).json();
  const it = s.items as Item[];
  const n = w.spoken.length;
  const back = it.map((i) => ({ id: i.id, kind: i.part, text: i.text, ...(i.continues ? { continues: true } : {}) }));
  const a = await (await w.h("u1")(post({ action: "save", drill: { id: s.drill.id, kind: "text" }, items: back }))).json();
  assertEquals(a.items.map((i: Item) => [i.id, i.text, i.continues ?? false]), it.map((i) => [i.id, i.text, i.continues ?? false]));
  const joined = [{ id: it[0].id, kind: "para", text: PARA }, { id: it[2].id, kind: "para", text: TEXT[1].text }];
  const b = await (await w.h("u1")(post({ action: "save", split_first: true, drill: { id: s.drill.id, kind: "text" }, items: joined }))).json();
  assertEquals(b.items.map((i: Item) => i.id), it.map((i) => i.id), "the rest keeps its id");
  assertEquals(w.spoken.length, n, "no file made again");
  // Starta prov again (the stored parts are sent back with `continues`)
  const st = await (await w.h("u1")(post({ action: "start", id: s.drill.id }))).json();
  assertEquals(st.items.map((i: Item) => i.continues ?? false), [false, true, false]);
  assertEquals(w.spoken.length, n);
});

Deno.test("D341: a resave of the joined paragraph without split_first is one part again; every stored row says continues", async () => {
  const w = world({ credits: 5000, splitFirst: true });
  const s = await (await w.h("u1")(post({ action: "save", start: true, split_first: true, drill: { kind: "text", said: true }, items: TEXT }))).json();
  const r = await (await w.h("u1")(post({ action: "save", drill: { id: s.drill.id, kind: "text" }, items: TEXT }))).json();
  assertEquals(r.items.length, 2);
  const rows = [...w.items.values()].filter((i) => i.drill_id === s.drill.id);
  assertEquals(rows.map((x) => x.continues), [false, false], "the key is in every row, so an old true is overwritten");
});

Deno.test("D341: `continues` is only kept on a paragraph after a paragraph", async () => {
  const w = world({ credits: 5000 });
  const s = await (await w.h("u1")(post({
    action: "save", start: true, drill: { kind: "text", said: true },
    items: [{ kind: "para", text: "Först.", continues: true }, { kind: "heading", text: "Rubrik", continues: true }, { kind: "para", text: "Sedan." }, { kind: "para", text: "Sist.", continues: true }],
  }))).json();
  assertEquals(s.items.map((i: Item) => i.continues ?? false), [false, false, false, true]);
});

Deno.test("D341: after a heading the paragraph is split; a long paragraph further down is not", async () => {
  const w = world({ credits: 5000, splitFirst: true });
  const s = await (await w.h("u1")(post({
    action: "save", start: true, split_first: true, drill: { kind: "text", said: true },
    items: [{ kind: "heading", text: "Fotosyntes" }, { kind: "para", text: PARA }, { kind: "para", text: PARA.replace("Syre", "Mer syre") }],
  }))).json();
  assertEquals(s.items.map((i: Item) => [i.part, i.continues ?? false]), [["heading", false], ["para", false], ["para", true], ["para", false]]);
});

Deno.test("D341: previous_text/next_text are sent for v2 models, capped, and never for v3 or v4", () => {
  const ctx = { previous: "a".repeat(300), next: "b".repeat(300) };
  const f = stitchFields("eleven_multilingual_v2", ctx);
  assertEquals([f.previous_text?.length, f.next_text?.length], [SPLIT_FIRST.contextMax, SPLIT_FIRST.contextMax]);
  assertEquals(stitchFields("eleven_flash_v2_5", { next: "Nästa." }), { next_text: "Nästa." });
  assertEquals(stitchFields("eleven_v3", ctx), {});
  assertEquals(stitchFields("eleven_v4", ctx), {});
  assertEquals(stitchFields("eleven_multilingual_v2"), {});
});

Deno.test("D341: DRILL_SPLIT_FIRST=admins splits only for an admin (Aron listens first); everyone else as before", async () => {
  const w = world({ credits: 5000, splitFirst: "admins" });
  w.admins.add("aron");
  const a = await (await w.h("aron")(post({ action: "save", start: true, split_first: true, drill: { kind: "text", said: true }, items: TEXT }))).json();
  assertEquals(a.items.length, 3, "Aron's text is split");
  const o = await (await w.h("u1")(post({ action: "save", start: true, split_first: true, drill: { kind: "text", said: true }, items: [{ kind: "para", text: PARA.replace("solen", "himlen") }] }))).json();
  assertEquals(o.items.length, 1, "another account's is not");
});
