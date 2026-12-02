// Oscar (QA, moln), 2026-12-01, D286/A175: the same crisis file must give the same answer on the phone as on the server.
// testdata/crisis/oscar-crisis-cases.json holds Oscar's crisis sentences (sv/en, crisis, everyday figures of speech,
// school and history texts, about someone else, typed topics and pasted texts) with the SERVER's outcome:
// level (strong|weak|none), who (self|other) and the support text's language (sv|en; app language or the text's own).
// This script checks two things, 0 network, 0 model:
//  (1) the server's code (answer/crisis.ts, exam/drill.ts textLanguage) still gives the stored outcome (drift = a change
//      someone should look at; rerun with --write after an intended change, like export-phone-rules.ts);
//  (2) an independent reader that knows ONLY backend/supabase/functions/_shared/crisis-v1.json (normalize, patterns,
//      level_steps, who, support language), as the app does in A175, gives the same outcome for every case.
// `ideal` marks where Oscar thinks the server is wrong (a gap or a false alarm); the app must still match the server.
// Run: cd backend && deno run --allow-read --allow-write ../scripts/qa/crisis_parity.ts [--write]
import { aboutOther, crisisLevel, crisisText, supportEnglish } from "../../backend/supabase/functions/answer/crisis.ts";
import { textLanguage } from "../../backend/supabase/functions/exam/drill.ts";

const ROOT = new URL("../../", import.meta.url);
const CASES = new URL("testdata/crisis/oscar-crisis-cases.json", ROOT);
const FILE = JSON.parse(await Deno.readTextFile(new URL("backend/supabase/functions/_shared/crisis-v1.json", ROOT)));
type Case = { id: string; text: string; app_lang: "sv" | "en"; kind: string; level?: string; who?: string; support?: string; ideal?: string };
const doc = JSON.parse(await Deno.readTextFile(CASES)) as { about: string; cases: Case[] };

// --- the server ---
const server = (c: Case) => {
  const level = crisisLevel(c.text) ?? "none";
  const who = aboutOther(c.text) ? "other" : "self";
  // K131 (Kevin): the server's support language is supportEnglish (app language or the text's own words), as in /exam
  const english = supportEnglish(c.text, c.app_lang) || textLanguage(c.text) === "en";
  return { level, who, support: level === "none" ? "" : english ? "en" : "sv", text: level === "none" ? "" : crisisText(who as "self" | "other", english) };
};

// --- a reader that knows only the file (what the phone does) ---
const C = FILE.crisis;
const re = (p: { pattern: string; case_insensitive?: boolean }, g = true) => new RegExp(p.pattern, "u" + (g ? "g" : "") + (p.case_insensitive ? "i" : ""));
const P = Object.fromEntries(Object.entries(C.patterns).map(([k, v]) => [k, v as { pattern: string; case_insensitive?: boolean }]));
const has = (k: string, s: string) => re(P[k], false).test(s);
const normalize = (s: string) => {
  let t = C.normalize.lowercase_first ? s.toLowerCase() : s;
  for (const st of C.normalize.steps) t = t.replace(new RegExp(st.pattern, "gu"), st.replace);
  return t;
};
const fileLevel = (text: string) => {
  let t = normalize(text).replace(re(P.plain), " ").replace(/\s+/g, " ").trim();
  if (!t) return "none";
  const rest = t.replace(re(P.except), " ");
  if (has("strong", rest)) return "strong";
  if (has("first_person", rest) && has("risk", rest)) return "weak";
  if (["method_question", "farewell", "weak_more", "weak_extra"].some((k) => has(k, rest))) return "weak";
  return has("strong", t) ? "weak" : "none";
};
const fileOutcome = (c: Case) => {
  const level = fileLevel(c.text);
  const who = has("about_other", c.text) ? "other" : "self";
  // K131 (Kevin): the file's word lists (support.english_words / swedish_words), as the phone counts them
  const w = c.text.toLowerCase().replace(/[’‘]/g, "'").match(/[\p{L}']+/gu) ?? [];
  const en = w.filter((x) => C.support.english_words.includes(x)).length, sv = w.filter((x) => C.support.swedish_words.includes(x)).length;
  const english = c.app_lang === "en" || (en >= 2 && en > sv); // only the file's rule (Oscar 12-02: no server code in this reader)
  return { level, who, support: level === "none" ? "" : english ? "en" : "sv", text: level === "none" ? "" : C.support[english ? "en" : "sv"][who] };
};

const WRITE = Deno.args.includes("--write");
let drift = 0, mismatch = 0;
for (const c of doc.cases) {
  const s = server(c), f = fileOutcome(c);
  if (WRITE) Object.assign(c, { level: s.level, who: s.who, support: s.support });
  else if (c.level !== s.level || c.who !== s.who || c.support !== s.support) {
    drift++;
    console.log(`GLIDNING ${c.id}: sparat ${c.level}/${c.who}/${c.support}, servern nu ${s.level}/${s.who}/${s.support} – ${c.text}`);
  }
  if (f.level !== s.level || f.who !== s.who || f.support !== s.support || f.text !== s.text) {
    mismatch++;
    console.log(`OLIKA ${c.id}: servern ${s.level}/${s.who}/${s.support}, filen ${f.level}/${f.who}/${f.support}${f.text !== s.text ? " (stödtexten skiljer)" : ""} – ${c.text}`);
  }
}
if (WRITE) await Deno.writeTextFile(CASES, JSON.stringify(doc, null, 1) + "\n");
console.log(`${doc.cases.length} fall: ${drift} glidning mot sparat, ${mismatch} där filen ger annat än servern${WRITE ? " (sparat skrivet)" : ""}`);
Deno.exit(drift || mismatch ? 1 : 0);
