// A175 (D286, K129): the sentences of Kevin's server test, with the verdict the file itself gives when it is read
// by JavaScript (the server's own engine). The app's test reads the same file with ICU (NSRegularExpression) and
// must give the same verdicts. Run after the file changes:  node tools/crisis/cases.mjs
import { readFileSync, writeFileSync } from "node:fs";

const rules = JSON.parse(readFileSync("backend/supabase/functions/_shared/crisis-v1.json", "utf8"));
const source = readFileSync("backend/supabase/functions/exam/k129_phone_rules_test.ts", "utf8");
const block = /const SENTENCES = \[([\s\S]*?)\n\];/.exec(source)[1];
const sentences = [...block.matchAll(/"((?:[^"\\]|\\.)*)"/g)].map((m) => JSON.parse(`"${m[1]}"`));

const P = rules.crisis.patterns;
const re = (p, g = false) => new RegExp(p.pattern, (g ? "g" : "") + "u" + (p.case_insensitive ? "i" : ""));
function normalize(text) {
  let t = rules.crisis.normalize.lowercase_first ? text.toLowerCase() : text;
  for (const s of rules.crisis.normalize.steps) t = t.replace(new RegExp(s.pattern, "gu"), s.replace);
  return t;
}
function level(text) {
  const t = normalize(text).replace(re(P.plain, true), " ").replace(/ +/g, " ").trim();
  if (!t) return null;
  const rest = t.replace(re(P.except, true), " ");
  if (re(P.strong).test(rest)) return "strong";
  if (re(P.first_person).test(rest) && re(P.risk).test(rest)) return "weak";
  if (["method_question", "farewell", "weak_more", "weak_extra"].some((k) => re(P[k]).test(rest))) return "weak";
  return re(P.strong).test(t) ? "weak" : null;
}

const cases = sentences.map((text) => ({ text, normalized: normalize(text), level: level(text), other: re(P.about_other).test(text) }));
writeFileSync("testdata/crisis/k129-sentences.json", JSON.stringify({ version: rules.version, cases }, null, 1) + "\n");
console.log(`${cases.length} sentences: ${cases.filter((c) => c.level === "strong").length} strong, ${cases.filter((c) => c.level === "weak").length} weak, ${cases.filter((c) => !c.level).length} none`);
