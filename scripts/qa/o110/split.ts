// O110/K125 (Oscar moln): the server's notes split (drill/notes.ts) on the shared cases S1–S9 and on the 30 O110 notes,
// each part then voiced as the drill handler does (voiceText per part, version VOICE_RULES_VERSION). Also: change the
// last line of a note and count which parts changed (only that part should be read again).
import { notesParts, NOTES_SPLIT_RULES } from "../../../backend/supabase/functions/drill/notes.ts";
import { voiceText } from "../../../backend/supabase/functions/drill/handler.ts";
import { VOICE_RULES_VERSION } from "../../../backend/supabase/functions/drill/voicerules.ts";
const shared = JSON.parse(await Deno.readTextFile(new URL("../../../testdata/notes/k125-split-cases.json", import.meta.url))).cases;
const notes = JSON.parse(await Deno.readTextFile(new URL("./notes.json", import.meta.url)));
const out: unknown[] = [];
for (const c of shared) {
  const r = notesParts(c.text);
  out.push({ id: "SP" + c.id, rules: NOTES_SPLIT_RULES, same_as_shared: JSON.stringify(r.parts) === JSON.stringify(c.parts), parts: r.parts, truncated: r.truncated });
}
for (const n of notes) {
  const lang = n.lang === "en" ? "English" : "";
  const r = notesParts(n.text);
  const lines = n.text.split("\n");
  const edited = lines.length > 1 ? [...lines.slice(0, -1), lines[lines.length - 1] + " (ändrad)"].join("\n") : n.text + " (ändrad)";
  const r2 = notesParts(edited);
  const changed = r2.parts.map((p, i) => (JSON.stringify(p) === JSON.stringify(r.parts[i]) ? null : i)).filter((i) => i !== null);
  out.push({
    id: "N" + n.id, lang: n.lang, rules: NOTES_SPLIT_RULES, voice_rules: VOICE_RULES_VERSION, chars: r.chars, truncated: r.truncated,
    parts: r.parts.map((p) => ({ kind: p.kind, text: p.text, spoken: voiceText(p.text, lang, VOICE_RULES_VERSION) })),
    edit_last_line: { parts_before: r.parts.length, parts_after: r2.parts.length, changed },
  });
}
// long notes: a whole subject as one document (blank line between notes), and one paragraph over 1 500 characters
const diff = (a: { parts: unknown[] }, b: { parts: unknown[] }) => {
  const A = a.parts.map((p) => JSON.stringify(p)), B = b.parts.map((p) => JSON.stringify(p));
  return { parts_before: A.length, parts_after: B.length, new_parts: B.filter((x) => !A.includes(x)).length };
};
for (const subj of ["H", "K", "M", "E", "B", "O"]) {
  const docs = notes.filter((n: { id: string }) => n.id[0] === subj).map((n: { text: string }) => n.text);
  const doc = docs.join("\n\n");
  const mid = Math.floor(docs.length / 2);
  const edited = docs.map((t: string, i: number) => (i === mid ? t + " Detta är tillagt." : t)).join("\n\n");
  out.push({ id: "L" + subj, kind: "a subject as one document, the middle note changed", ...diff(notesParts(doc), notesParts(edited)) });
}
const long = Array.from({ length: 40 }, (_, i) => `Mening nummer ${i + 1} handlar om fotosyntesen och om hur växten gör socker av ljus, vatten och koldioxid.`).join(" ");
const longEdited = "Inledning. " + long;
const lp = notesParts(long), le = notesParts(longEdited);
out.push({ id: "LLONG", kind: "one paragraph over 1 500 characters, a sentence added at the start", lengths: lp.parts.map((p) => p.text.length), ...diff(lp, le) });
const longEnd = long + " Detta är tillagt sist.";
out.push({ id: "LLONG-END", kind: "the same paragraph, a sentence added at the end", ...diff(lp, notesParts(longEnd)) });
console.log(JSON.stringify({ out }, null, 1));
