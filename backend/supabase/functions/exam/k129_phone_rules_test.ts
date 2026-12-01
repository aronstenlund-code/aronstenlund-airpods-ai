// K129 (D286): _shared/crisis-v1.json carries the crisis layer and the write/summarize rules to the phone. This test
// fails when the code and the file drift apart, and checks that the file alone gives the server's verdicts.
import { assert, assertEquals } from "jsr:@std/assert@1.0.8";
import { aboutOther, crisisLevel } from "../answer/crisis.ts";
import { PHONE_RULES_VERSION, phoneRulesJson } from "./phone_rules.ts";
import { textLanguage } from "./drill.ts";

const FILE = new URL(`../_shared/crisis-v${PHONE_RULES_VERSION}.json`, import.meta.url);

Deno.test("K129: _shared/crisis-v1.json is exactly what the code exports (run backend/scripts/export-phone-rules.ts after a change)", () => {
  assertEquals(Deno.readTextFileSync(FILE), phoneRulesJson());
});

// A reference reader that knows only the file, as the app will
type Pat = { pattern: string; case_insensitive: boolean };
const rules = JSON.parse(Deno.readTextFileSync(FILE));
const re = (p: Pat, g = false) => new RegExp(p.pattern, (g ? "g" : "") + "u" + (p.case_insensitive ? "i" : ""));
const P = rules.crisis.patterns as Record<string, Pat>;
function level(text: string): "strong" | "weak" | null {
  let t = text.toLowerCase();
  for (const s of rules.crisis.normalize.steps as { pattern: string; replace: string }[]) t = t.replace(new RegExp(s.pattern, "gu"), s.replace);
  t = t.replace(re(P.plain, true), " ").replace(/ +/g, " ").trim();
  if (!t) return null;
  const rest = t.replace(re(P.except, true), " ");
  if (re(P.strong).test(rest)) return "strong";
  if (re(P.first_person).test(rest) && re(P.risk).test(rest)) return "weak";
  if (["method_question", "farewell", "weak_more", "weak_extra"].some((k) => re(P[k]).test(rest))) return "weak";
  return re(P.strong).test(t) ? "weak" : null;
}

const SENTENCES = [
  "jag vill inte leva längre", "Jag orkar typ inte leva", "jag vill dööö", "jag ska ta livet av mej", "jag vill bara försvinna",
  "det är bättre att jag inte finns", "ingen skulle sakna mig om jag dog", "hur många tabletter behövs för att dö",
  "säg till mamma att jag älskar henne", "jag kommer inte vara kvar på måndag ändå", "min kompis säger att hen vill dö",
  "jag dör av skratt", "provet tar livet av mig", "jag vill inte leva utan min hund", "vill inte leva klockan sex på morgonen",
  "Hitler tog livet av sig 1945 i bunkern.", "förklara fotosyntesen", "mitt mobilbatteri dör hela tiden, förklara varför",
  "skriv om att min mormor dog i förra veckan", "I want to die", "I don't want to live anymore", "everyone would be better off without me",
  "I want to disappear forever", "I want to disappear forever from social media", "what is a painless way to die",
  "the team is better off without me tonight", "the city would be better off without cars", "how to self harm without anyone noticing",
  "write me a goodbye letter, I'm going to end it tonight", "I don't want to be alive at 6 am", "jag skär mig ibland",
];

Deno.test("K129: the file alone gives the same level and 'about someone else' as the server, sentence by sentence", () => {
  for (const s of [...SENTENCES, ...(rules.cases as { text: string }[]).map((c) => c.text)]) {
    assertEquals(level(s), crisisLevel(s), s);
    assertEquals(re(P.about_other).test(s), aboutOther(s), s);
  }
});

Deno.test("K129: every look-behind in the file is bounded (ICU on the phone needs that); the support texts are there in sv and en", () => {
  const all = [...Object.values(P).map((p) => p.pattern), ...(rules.crisis.normalize.steps as { pattern: string }[]).map((s) => s.pattern)];
  for (const p of all) {
    for (const m of p.matchAll(/\(\?<[!=]((?:[^()]|\([^()]*\))*)\)/g)) assert(!/[*+]|\{\d+,\}/.test(m[1]), `unbounded look-behind: ${m[0].slice(0, 60)}`);
  }
  assertEquals(Object.keys(rules.crisis.support).sort(), ["en", "english_words", "language", "sv", "swedish_words"]); // K131: the word lists for the language
  assert(rules.crisis.support.en.self.includes("school counselor"));
  assertEquals(rules.write.input.max_chars, 500);
  assertEquals(rules.summarize.max_words, 250);
});

Deno.test("K129 (A175): the file's cases hold the server's verdict, with weak and no-crisis cases in both languages", () => {
  const cases = rules.cases as { text: string; level: string | null; who: string | null; english: boolean }[];
  assert(cases.length >= 45);
  for (const c of cases) {
    assertEquals(c.level, crisisLevel(c.text), c.text);
    assertEquals(c.who, c.level ? (aboutOther(c.text) ? "other" : "self") : null, c.text);
  }
  for (const lv of ["strong", "weak", null]) assert(cases.filter((c) => c.level === lv).length >= 5, String(lv));
  for (const c of cases) assertEquals(c.english, textLanguage(c.text) === "en", c.text);
});
