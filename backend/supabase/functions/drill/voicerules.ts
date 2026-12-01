import { numbersToSpeech } from "../answer/svnum.ts";
/**
 * K74 (Aron: "ibland låter det rätt konstigt"): the last step of the text the voice reads (`voiceText`), after
 * numbers, units and formulas became words (K18, K66, K67). A table, so a rule is one line. Only what the voice gets
 * changes; the display text (`screen`, the stored question and answer) is never touched.
 * Rules are versioned (`drills.voice_rules`): a drill made before K74 keeps version 1 (the same hashes, so no file
 * is made again and nothing is counted again when it is edited or started); new drills get version 2.
 */
export const VOICE_RULES_VERSION = 6; // K125 (D276): notes – abbreviations first, subscripts, numbered lines (notesVoice)

/**
 * K115 (D253): Aron heard "1999" as "nittonhundranittionien". The text was right ("nittonhundranittionio"), but every
 * x9 from 39 to 99 ends in "-tionio", which looks like a "-tion" word (station, nationen). UNTESTED ASSUMPTION that
 * this is what the voice stumbles on (D180: nobody listens); the tens and the nine are written apart ("nittio nio"),
 * as they are said. Used by the drill voice (rules version 4) and every spoken Swedish answer.
 */
export function splitNine(t: string): string {
  return t.replace(/(trettio|fyrtio|femtio|sextio|sjuttio|åttio|nittio)nio(?![\p{L}])/giu, "$1 nio");
}

/**
 * K74 part 2: ElevenLabs v4, prepared but off. A drill may ask for it only when drill_settings.allow_eleven_v4 = 1
 * (default 0, so no call is ever made with it now). With drill_settings.v4_pause_tag = 1 the long answer's file
 * starts with ONE audio tag, a short pause, so the answer does not run straight on from the question.
 * The tag's spelling for v4 is an untested assumption (v3's documented tags are in square brackets); the A/B script
 * (scripts/k74-ab.py, run only after Aron's yes, D180) is how it gets checked.
 */
export const V4_MODEL = "eleven_v4";
export const V4_PAUSE_TAG = "[short pause]";
/** The long answer's voice text and its short-answer boundary with the pause tag in front (v4 only). */
export function withPauseTag(text: string, shortChars: number): { text: string; shortChars: number } {
  return { text: `${V4_PAUSE_TAG} ${text}`, shortChars: shortChars + V4_PAUSE_TAG.length + 1 };
}

// deno-lint-ignore no-explicit-any
type To = string | ((...m: any[]) => string);
export interface VoiceRule {
  /** what the rule is for (tests and the report) */
  kind: "abbreviation" | "parenthesis" | "slash" | "list" | "symbol" | "quote" | "number" | "space" | "formula" | "unit";
  lang: "sv" | "en" | "*";
  re: RegExp;
  to: To;
}

const cap = (s: string) => /^\p{Ll}\p{Lu}/u.test(s) ? s : s.charAt(0).toUpperCase() + s.slice(1);
/** keeps a capital letter at the start of a sentence ("Ca 300" -> "Cirka 300", "Obs!" -> "Observera!") */
const keepCase = (word: string) => (m: string) => /^\p{Lu}/u.test(m) ? cap(word) : word;

export const VOICE_RULES: VoiceRule[] = [
  // ---------- abbreviations (t.ex., bl.a., osv., ca, s. and nr are already words from K25/K67) ----------
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])fr\.\s?o\.\s?m\.?/giu, to: keepCase("från och med") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])t\.\s?o\.\s?m\.?/giu, to: keepCase("till och med") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])kap\.\s?(?=[\p{N}\p{L}])/giu, to: keepCase("kapitel ") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])inkl\.(?=\s)/giu, to: keepCase("inklusive") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])exkl\.(?=\s)/giu, to: keepCase("exklusive") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])ung\.(?=\s)/giu, to: keepCase("ungefär") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])jfr\.?(?=\s)/giu, to: keepCase("jämför") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])obs[.!]?(?=\s)/giu, to: (m) => (/^\p{Lu}/u.test(m) ? "Observera" : "observera") + (m.endsWith("!") ? "!" : "") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])etc\.?(?![\p{L}])/giu, to: "etcetera" },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])ca(?=\s)/gu, to: "cirka" },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])Ca(?=\s+[\p{N}\p{Ll}])/gu, to: "Cirka" },
  // "trehundra stycken. elever" (the abbreviation's full stop was left in the middle of the sentence)
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])stycken\.(?=\s+\p{Ll})/gu, to: "stycken" },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])e\.\s?g\.,?/giu, to: (m) => (/^E/.test(m) ? "For example" : "for example") + (m.endsWith(",") ? "," : "") },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])i\.\s?e\.,?/giu, to: (m) => (/^I/.test(m) ? "That is" : "that is") + (m.endsWith(",") ? "," : "") },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])etc\.?(?![\p{L}])/giu, to: "et cetera" },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])vs\.?(?=\s)/giu, to: "versus" },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])approx\.(?=\s)/giu, to: "approximately" },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])ca\.?(?=\s+\p{N})/giu, to: "about" },
  // ---------- parentheses: said as a short aside, between commas ----------
  // "Fotosyntesen (som sker i bladen) ger" -> "Fotosyntesen, som sker i bladen, ger"; "... socker (glukos)." -> ", glukos."
  { kind: "parenthesis", lang: "*", re: /\s*[([]\s*([^()[\]]{1,120}?)\s*[)\]]\s*(?=[.!?,;:]|$)/gu, to: (_m, x) => `, ${x}` },
  { kind: "parenthesis", lang: "*", re: /\s*[([]\s*([^()[\]]{1,120}?)\s*[)\]]\s*/gu, to: (_m, x) => `, ${x}, ` },
  // ---------- slash between two words (formulas and units were said before this step) ----------
  { kind: "slash", lang: "sv", re: /(?<![\p{L}])(och)\/(eller)(?![\p{L}])/giu, to: (_m, a) => `${a} eller` },
  { kind: "slash", lang: "sv", re: /(\p{L}{2,})\s?\/\s?(\p{L}{2,})/gu, to: (_m, a, b) => `${a} eller ${b}` },
  { kind: "slash", lang: "en", re: /(?<![\p{L}])(and)\/(or)(?![\p{L}])/giu, to: (_m, a) => `${a} or` },
  { kind: "slash", lang: "en", re: /(\p{L}{2,})\s?\/\s?(\p{L}{2,})/gu, to: (_m, a, b) => `${a} or ${b}` },
  // ---------- list marks left inside a line ("Se punkterna: • luft • vatten") ----------
  { kind: "list", lang: "*", re: /\s*[•·▪◦‣]\s*/gu, to: ", " },
  { kind: "list", lang: "*", re: /:\s*,\s*/gu, to: ": " },
  // ---------- symbols left after the number words ----------
  { kind: "symbol", lang: "sv", re: /\s?~\s?(?=\S)/gu, to: " ungefär " },
  { kind: "symbol", lang: "sv", re: /\s?%/gu, to: " procent" },
  { kind: "symbol", lang: "sv", re: /\s?°\s?C(?![\p{L}])/gu, to: " grader Celsius" },
  { kind: "symbol", lang: "sv", re: /\s?°/gu, to: " grader" },
  { kind: "symbol", lang: "sv", re: /\s?&\s?/gu, to: " och " },
  { kind: "symbol", lang: "en", re: /\s?~\s?(?=\S)/gu, to: " about " },
  { kind: "symbol", lang: "en", re: /\s?°\s?C(?![\p{L}])/gu, to: " degrees Celsius" },
  { kind: "symbol", lang: "en", re: /\s?°\s?F(?![\p{L}])/gu, to: " degrees Fahrenheit" },
  { kind: "symbol", lang: "en", re: /\s?°/gu, to: " degrees" },
  { kind: "symbol", lang: "en", re: /\s?→\s?/gu, to: " leads to " },
  { kind: "symbol", lang: "en", re: /\s?±\s?/gu, to: " plus or minus " },
  { kind: "symbol", lang: "en", re: /\s?≈\s?/gu, to: " is about " },
  { kind: "symbol", lang: "en", re: /\s?&\s?/gu, to: " and " },
  { kind: "symbol", lang: "*", re: /\s?[*#|]\s?/gu, to: " " },
  // ---------- quotation marks: the voice reads the words, the marks only make it stumble ----------
  { kind: "quote", lang: "*", re: /["“”„«»]/gu, to: "" },
  { kind: "quote", lang: "*", re: /(?<![\p{L}])'([^']{1,80})'(?![\p{L}])/gu, to: "$1" },
  // numbers: years and decimals are words before this step in Swedish (toSpeech); English keeps digits (D182)
  // ---------- spaces and punctuation the rules above leave ----------
  { kind: "space", lang: "*", re: /\s+([,.!?;:])/gu, to: "$1" },
  { kind: "space", lang: "*", re: /,\s*,+/gu, to: "," },
  { kind: "space", lang: "*", re: /,([.!?])/gu, to: "$1" },
  { kind: "space", lang: "*", re: /^\s*,\s*/gu, to: "" },
  { kind: "space", lang: "*", re: /\s{2,}/gu, to: " " },
];

// ---------- K75 (Oscar O68): version 3 ----------
const NUM_SV = String.raw`(?:noll|en|ett|två|tre|fyra|fem|sex|sju|åtta|nio|tio|elva|tolv|\p{L}*(?:ton|tio|hundra|tusen|miljoner|miljon)|\p{L}+(?:ett|en|två|tre|fyra|fem|sex|sju|åtta|nio))`;
/** the formula's name, with a capital letter when it starts a sentence ("CO2 och CH4 ..." -> "Koldioxid och metan ...") */
const atStart = (name: string) => (m: string, k: string, off: number, all: string) => {
  const start = /(?:^|[.!?]\s+)$/.test(all.slice(0, off));
  const w = (k ? `${k} ` : "") + name;
  return start && !k ? cap(w) : w;
};
/** Common chemical formulas as their names (else the voice says "se ha fyra"); before numbers become words. */
const FORMULAS: [string, string, string][] = [
  ["CO2", "koldioxid", "carbon dioxide"], ["CO", "kolmonoxid", "carbon monoxide"], ["O2", "syre", "oxygen"], ["O3", "ozon", "ozone"],
  ["H2O", "vatten", "water"], ["CH4", "metan", "methane"], ["H2", "vätgas", "hydrogen"], ["N2", "kvävgas", "nitrogen"],
  ["NaCl", "natriumklorid", "sodium chloride"], ["C6H12O6", "glukos", "glucose"], ["H2SO4", "svavelsyra", "sulphuric acid"],
  ["HCl", "saltsyra", "hydrochloric acid"], ["NH3", "ammoniak", "ammonia"], ["SO2", "svaveldioxid", "sulphur dioxide"],
  ["NO2", "kvävedioxid", "nitrogen dioxide"], ["CaCO3", "kalciumkarbonat", "calcium carbonate"], ["NaOH", "natriumhydroxid", "sodium hydroxide"],
];
/** O105-3: a formula read as written: each element symbol's letters, its count in words ("H2O" -> "H två O"). */
const DIGITS: Record<"sv" | "en", string[]> = {
  sv: ["noll", "ett", "två", "tre", "fyra", "fem", "sex", "sju", "åtta", "nio", "tio", "elva", "tolv"],
  en: ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"],
};
export function spelledFormula(f: string, lang: "sv" | "en"): string {
  return [...f.matchAll(/([A-Z][a-z]?)(\d*)/g)].map(([, el, n]) => [
    el.toUpperCase().split("").join(" "),
    n ? (DIGITS[lang][Number(n)] ?? n) : "",
  ].filter(Boolean).join(" ")).join(" ");
}
/** Version 5 (O105-3, Oscar): when the same sentence already names the substance ("H2O är vatten"), the formula is read
 *  as written, so what the student learns is still there; otherwise it is the name as before. */
const formulaV5 = (f: string, name: string, lang: "sv" | "en") => (m: string, k: string, off: number, all: string) => {
  const from = Math.max(all.lastIndexOf(".", off), all.lastIndexOf("!", off), all.lastIndexOf("?", off)) + 1;
  const endRel = all.slice(off).search(/[.!?]/);
  const sentence = all.slice(from, endRel < 0 ? all.length : off + endRel).toLowerCase();
  const named = new RegExp(String.raw`(?<![\p{L}])${name.toLowerCase()}(?![\p{L}])`, "u").test(sentence);
  if (!named) return atStart(name)(m, k, off, all);
  return (k ? `${k} ` : "") + spelledFormula(f, lang);
};
const FORMULA_RULES_V5: VoiceRule[] = FORMULAS.flatMap(([f, sv, en]): VoiceRule[] => [
  { kind: "formula", lang: "sv", re: new RegExp(String.raw`(?<![\p{L}\p{N}])(\d*)${f}(?![\p{L}\p{N}₀-₉])`, "gu"), to: formulaV5(f, sv, "sv") },
  { kind: "formula", lang: "en", re: new RegExp(String.raw`(?<![\p{L}\p{N}])(\d*)${f}(?![\p{L}\p{N}₀-₉])`, "gu"), to: formulaV5(f, en, "en") },
]);

/** Version 3, before the text is made speakable (numbers, formulas and "/" are still as written). */
export const VOICE_RULES_PRE_V3: VoiceRule[] = [
  // "CH4 + 2O2 -> CO2 + 2H2O": a coefficient stays a number ("två syre"), the formula becomes its name
  ...FORMULAS.flatMap(([f, sv, en]): VoiceRule[] => [
    { kind: "formula", lang: "sv", re: new RegExp(String.raw`(?<![\p{L}\p{N}])(\d*)${f}(?![\p{L}\p{N}₀-₉])`, "gu"), to: atStart(sv) },
    { kind: "formula", lang: "en", re: new RegExp(String.raw`(?<![\p{L}\p{N}])(\d*)${f}(?![\p{L}\p{N}₀-₉])`, "gu"), to: atStart(en) },
  ]),
  { kind: "slash", lang: "en", re: /(?<![\p{L}])w\/o(?![\p{L}])/giu, to: "without" },
  { kind: "slash", lang: "en", re: /(?<![\p{L}])w\/(?=\s|\p{L})/giu, to: "with " },
  { kind: "slash", lang: "sv", re: /(?<![\p{L}])m\.\s?h\.\s?a\.?/giu, to: "med hjälp av" },
  // a numbered list in running text: "argument: 1) tonåringar sover mer, 2) de lär sig bättre" -> no "ett)" said
  { kind: "list", lang: "*", re: /(^|[\s:;,])\(?\d{1,2}\)\s+/gu, to: "$1" },
  { kind: "list", lang: "*", re: /(^|[\s:;,])\(?[a-h]\)\s+/gu, to: "$1" },
];
/** Version 3, after the text is speakable; run before the version 2 table (whose last rules tidy spaces). */
export const VOICE_RULES_V3: VoiceRule[] = [
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])enl\.(?=\s)/giu, to: keepCase("enligt") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])fig\.\s?(?=[\p{N}\p{L}])/giu, to: keepCase("figur ") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])milj\.(?=\s)/giu, to: "miljoner" },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])mdr\.?(?=\s)/giu, to: "miljarder" },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])ggr\.?(?![\p{L}])/giu, to: "gånger" },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])Sthlm(?![\p{L}])/gu, to: "Stockholm" },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])Gbg(?![\p{L}])/gu, to: "Göteborg" },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])Ex(?:\.|:)\s*/gu, to: "Till exempel: " },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])ex\.(?=\s)/gu, to: "till exempel" },
  { kind: "abbreviation", lang: "en", re: /(?<=\d)\s?ft(?![\p{L}])/gu, to: " feet" },
  { kind: "abbreviation", lang: "en", re: /(?<=\d)\s?(?:sec|secs)\.?(?![\p{L}])/gu, to: " seconds" },
  { kind: "abbreviation", lang: "en", re: /(?<=\d)\s?(?:min|mins)\.?(?![\p{L}])/gu, to: " minutes" },
  { kind: "abbreviation", lang: "en", re: /(?<=\d)\s?(?:hr|hrs)\.?(?![\p{L}])/gu, to: " hours" },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])a\.\s?m\.(?=\s|$|[,;])/gu, to: "a m" },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])p\.\s?m\.(?=\s|$|[,;])/gu, to: "p m" },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])Ex(?:\.|:)\s*/gu, to: "For example: " },
  { kind: "symbol", lang: "sv", re: /\s?<\s?/gu, to: " är mindre än " },
  { kind: "symbol", lang: "sv", re: /\s?>\s?/gu, to: " är större än " },
  { kind: "symbol", lang: "en", re: /\s?<\s?/gu, to: " is less than " },
  { kind: "symbol", lang: "en", re: /\s?>\s?/gu, to: " is greater than " },
  // "→" between two short things is "gives" (a reaction), between clauses "so"
  { kind: "symbol", lang: "en", re: /(\S+(?:\s\S+)?)\s?→\s?(?=(\S+(?:\s\S+)?)(?:[.,;!?]|$))/gu, to: (_m, a) => `${a} gives ` },
  { kind: "symbol", lang: "en", re: /\s?→\s?/gu, to: ", so " },
  // a unit letter after a number said as a word ("tio N", "femtusen åttahundra K")
  { kind: "unit", lang: "sv", re: new RegExp(String.raw`(?<![\p{L}])(${NUM_SV})\s(kN|N|K|J|kJ|W|kW|MW|V|Pa|kPa|Hz|kHz)(?![\p{L}\d])`, "gu"),
    to: (_m, n, u) => `${n} ${({ kN: "kilonewton", N: "newton", K: "kelvin", J: "joule", kJ: "kilojoule", W: "watt", kW: "kilowatt", MW: "megawatt", V: "volt", Pa: "pascal", kPa: "kilopascal", Hz: "hertz", kHz: "kilohertz" } as Record<string, string>)[u]}` },
  { kind: "unit", lang: "en", re: /(?<=\d)\s?(kN|N|K|J|kJ|W|kW|V|Pa|Hz)(?![\p{L}\d])/gu,
    to: (_m, u) => ` ${({ kN: "kilonewtons", N: "newtons", K: "kelvin", J: "joules", kJ: "kilojoules", W: "watts", kW: "kilowatts", V: "volts", Pa: "pascals", Hz: "hertz" } as Record<string, string>)[u]}` },
  // a semicolon is a full stop to the voice
  { kind: "space", lang: "*", re: /\s*;\s*(\p{L}{1,2})/gu, to: (_m, c) => `. ${cap(c)}` },
  // "kWh/dag" is "per dag", never "eller dag" (before the version 2 slash rule)
  { kind: "slash", lang: "sv", re: /(\p{L}+)\s?\/\s?(dag|dygn|timme|timmen|år|året|månad|vecka|sekund|minut|person|elev|invånare|styck|liter|kilo)(?![\p{L}])/gu, to: "$1 per $2" },
  { kind: "slash", lang: "en", re: /(\p{L}+)\s?\/\s?(day|hour|year|month|week|second|minute|person|student|litre|liter|kilo)(?![\p{L}])/gu, to: "$1 per $2" },
  { kind: "unit", lang: "sv", re: /(?<![\p{L}])kWh(?![\p{L}])/gu, to: "kilowattimmar" },
  { kind: "unit", lang: "en", re: /(?<![\p{L}])kWh(?![\p{L}])/gu, to: "kilowatt hours" },
  { kind: "unit", lang: "en", re: /(?<=\d\+?)\s?(km|m|cm|mm|kg|g)(?![\p{L}\d²³])/gu,
    to: (_m, u) => ` ${({ km: "kilometres", m: "metres", cm: "centimetres", mm: "millimetres", kg: "kilograms", g: "grams" } as Record<string, string>)[u]}` },
  { kind: "symbol", lang: "en", re: /(\d+)\+(?=\s)/gu, to: "more than $1" },
  { kind: "symbol", lang: "sv", re: /(\d+)\+(?=\s)/gu, to: "fler än $1" },
];

/** Where a long sentence may be cut, best first: after a semicolon or colon, then before a conjunction after a comma. */
const CUTS: Record<"sv" | "en", RegExp> = {
  sv: /(?:;|:|,(?=\s+(?:men|och|så|eftersom|därför|vilket|medan|alltså|för att|så att|fast|trots att|samtidigt som)\s))/giu,
  en: /(?:;|:|,(?=\s+(?:but|and|so|because|which|while|since|although|though|yet)\s))/giu,
};
export const LONG_SENTENCE_WORDS = 30;
const words = (s: string) => s.trim().split(/\s+/).filter(Boolean).length;

/** A sentence over 30 words is cut where it breathes (closest to the middle, at least 6 words on each side). */
export function splitLong(sentence: string, lang: "sv" | "en"): string[] {
  if (words(sentence) <= LONG_SENTENCE_WORDS) return [sentence];
  const re = new RegExp(CUTS[lang].source, "giu");
  const total = words(sentence);
  let best: { at: number; len: number; score: number } | null = null;
  let m: RegExpExecArray | null;
  while ((m = re.exec(sentence))) {
    const left = words(sentence.slice(0, m.index));
    if (left < 6 || total - left < 6) continue;
    const score = Math.abs(total / 2 - left) + (m[0] === ";" || m[0] === ":" ? -3 : 0);
    if (!best || score < best.score) best = { at: m.index, len: m[0].length, score };
  }
  if (!best) {
    // no conjunction: a plain comma closest to the middle (still a breath), never inside a number
    const c = /,(?=\s)/g;
    while ((m = c.exec(sentence))) {
      const left = words(sentence.slice(0, m.index));
      if (left < 6 || total - left < 6) continue;
      const score = Math.abs(total / 2 - left);
      if (!best || score < best.score) best = { at: m.index, len: 1, score };
    }
  }
  if (!best) {
    // nor a comma: before "because"/"eftersom" (the sentence goes on as "Det är för att ..." / "That is because ...")
    const b = lang === "en" ? /\s(?=because\s)/g : /\s(?=eftersom\s)/g;
    while ((m = b.exec(sentence))) {
      const left = words(sentence.slice(0, m.index));
      if (left < 6 || total - left < 6) continue;
      const score = Math.abs(total / 2 - left);
      if (!best || score < best.score) best = { at: m.index, len: 1, score };
    }
    if (best) {
      const a = sentence.slice(0, best.at).trim();
      const rest = sentence.slice(best.at + 1).trim().replace(/^(?:because|eftersom)\s+/i, "");
      const b2 = lang === "en" ? `That is because ${rest}` : `Det beror på att ${rest}`;
      return [...splitLong(`${a}.`, lang), ...splitLong(b2, lang)];
    }
  }
  if (!best) return [sentence];
  const a = sentence.slice(0, best.at).trim();
  let b = sentence.slice(best.at + best.len).trim();
  // "..., och det kan" -> "... . Det kan"; "..., men X" -> ". Men X" (the conjunction stays when it carries meaning)
  b = b.replace(/^(?:och|and)\s+/iu, "");
  b = cap(b);
  return [...splitLong(/[.!?]$/.test(a) ? a : `${a}.`, lang), ...splitLong(b, lang)];
}

/** The rules for one language ("" = Swedish), then long sentences cut. */
/** K75: the version 3 rules that run before the text is made speakable (formulas, "w/", numbered lists). */
export function preVoice(text: string, lang = "", version = 3): string {
  if (version < 3) return text;
  const L = /^english$/i.test(lang) ? "en" : lang ? "other" : "sv";
  let t = text;
  // O105-3: from version 5 the formulas use FORMULA_RULES_V5 (earlier drills keep theirs, so their hashes hold)
  const rules = version >= 5 ? [...FORMULA_RULES_V5, ...VOICE_RULES_PRE_V3.filter((r) => r.kind !== "formula")] : VOICE_RULES_PRE_V3;
  for (const r of rules) if (r.lang === "*" || r.lang === L) t = t.replace(r.re, r.to as never);
  return t;
}

export function polishVoice(text: string, lang = "", version = 2): string {
  const L: "sv" | "en" = /^english$/i.test(lang) ? "en" : lang ? "en" : "sv";
  // other foreign languages (Spanish, German ...) only get the language-neutral rules
  const only = lang && !/^english$/i.test(lang) ? "*" : null;
  let t = text;
  for (const r of [...(version >= 3 ? VOICE_RULES_V3 : []), ...VOICE_RULES]) {
    if (r.lang !== "*" && (only || r.lang !== L)) continue;
    t = t.replace(r.re, r.to as never);
  }
  const sentences = t.split(/(?<=[.!?])\s+(?=["“„«(]?[\p{Lu}\p{N}])/u);
  const out0 = sentences.flatMap((s) => splitLong(s, L)).join(" ").replace(/\s{2,}/g, " ").trim();
  const out = version >= 4 && L === "sv" && !only ? splitNine(out0) : out0;
  // K75: the text ends with a stop, so the voice ends calmly ("... med mera", "every 5 seconds" had lost theirs)
  return version >= 3 && out && !/[.!?…:]["”»)]*$/.test(out) ? `${out}.` : out;
}

// ---------- K125 (D276): version 6, notes read in the AirPods ----------
const SUB = "₀₁₂₃₄₅₆₇₈₉";
const NUM_WORD: Record<"sv" | "en", string[]> = {
  sv: ["Noll", "Ett", "Två", "Tre", "Fyra", "Fem", "Sex", "Sju", "Åtta", "Nio", "Tio", "Elva", "Tolv", "Tretton", "Fjorton", "Femton", "Sexton", "Sjutton", "Arton", "Nitton", "Tjugo"],
  en: ["Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve", "Thirteen", "Fourteen", "Fifteen", "Sixteen", "Seventeen", "Eighteen", "Nineteen", "Twenty"],
};
/** keeps the case of the abbreviation's first letter ("Kl." -> "Klockan", "kl." -> "klockan") */
const asIn = (word: string) => (m: string) => /^\p{Lu}/u.test(m) ? cap(word) : word;
/**
 * Version 6, run FIRST (before list marks are stripped and numbers become words), so an abbreviation's full stop no
 * longer reads as a sentence end ("resp. 16" was "respektive Sexton", "i.e. H2O" was "that is Water").
 */
const MONTHS_SV: Record<string, string> = { jan: "januari", feb: "februari", apr: "april", jun: "juni", jul: "juli", aug: "augusti", sep: "september", sept: "september", okt: "oktober", nov: "november", dec: "december" };
const MONTHS_EN: Record<string, string> = { jan: "January", feb: "February", mar: "March", apr: "April", jun: "June", jul: "July", aug: "August", sep: "September", sept: "September", oct: "October", nov: "November", dec: "December" };
const UNIT_TOP = "g|kg|mg|mol|kr|km|cm|mm|l|dl|cl|ml|kJ|J|W|slag|varv|ord|st|kcal|beats|words";
const UNIT_BOTTOM: Record<string, [string, string]> = {
  mol: ["mol", "mole"], l: ["liter", "litre"], kg: ["kilogram", "kilogram"], g: ["gram", "gram"], st: ["styck", "piece"],
  h: ["timme", "hour"], s: ["sekund", "second"], min: ["minut", "minute"], dm3: ["kubikdecimeter", "cubic decimetre"], "dm³": ["kubikdecimeter", "cubic decimetre"],
  år: ["år", "year"], dag: ["dag", "day"], vecka: ["vecka", "week"], person: ["person", "person"],
};
export const NOTES_RULES_V6: VoiceRule[] = [
  // Oscar O110 omtest (5): two or more arrows in one sentence are a chain ("sun → producers → consumers": "to")
  // only short word groups without digits on every side ("ökning 12 % → 1,12, minskning 12 % → 0,88" is not a chain)
  { kind: "symbol", lang: "sv", re: /(?<![\p{L}\p{N}])\p{L}+(?: \p{L}+){0,2}(?:\s?→\s?\p{L}+(?: \p{L}+){0,2}){2,}(?![\p{L}\p{N}])/gu, to: (m) => m.replace(/\s?→\s?/gu, " till ") },
  { kind: "symbol", lang: "en", re: /(?<![\p{L}\p{N}])\p{L}+(?: \p{L}+){0,2}(?:\s?→\s?\p{L}+(?: \p{L}+){0,2}){2,}(?![\p{L}\p{N}])/gu, to: (m) => m.replace(/\s?→\s?/gu, " to ") },
  // (4): "≈" in Swedish is "är ungefär" ("pH ≈ 1"); "(≈ 10 %)" is "(ungefär 10 %)" / "(about 10 %)"
  { kind: "symbol", lang: "sv", re: /\(\s?≈\s?/gu, to: "(ungefär " },
  { kind: "symbol", lang: "en", re: /\(\s?≈\s?/gu, to: "(about " },
  // Oscar omtest 00:02 (2): after a verb in the same clause it is only "ungefär" ("har pH ≈ 1", "är ≈ 20"); not after
  // "ger"/"gives", where a new subject follows ("ger A ≈ 12" is "ger A är ungefär tolv")
  { kind: "symbol", lang: "sv", re: /(?<=(?<![\p{L}])(?:är|har|hade|blir|blev|var|väger|vägde|kostar|kostade)(?![\p{L}])[^.!?,;≈]{0,25})\s?≈\s?/gu, to: " ungefär " },
  { kind: "symbol", lang: "sv", re: /\s?≈\s?/gu, to: " är ungefär " },
  // Oscar omtest 09:02: the same in English ("is ≈ 10 million" was "is is about")
  { kind: "symbol", lang: "en", re: /(?<=(?<![\p{L}])(?:is|are|was|were|has|have|had|weighs|weighed|costs|cost|be|been)(?![\p{L}])[^.!?,;≈]{0,25})\s?≈\s?/giu, to: " about " },
  // ASCII arrows are arrows ("ocean -> water vapour" was "is greater than")
  { kind: "symbol", lang: "*", re: /\s?-+>\s?/gu, to: " → " },
  { kind: "symbol", lang: "*", re: /\s?=>\s?/gu, to: " ⇒ " },
  // O110 F5.5: a unit over a unit is "per" ("18,02 g/mol" -> "gram per mol", "slag/min" -> "slag per minut")
  { kind: "unit", lang: "sv", re: new RegExp(String.raw`(?<![\p{L}])(${UNIT_TOP})\s?\/\s?(mol|l|kg|g|st|h|s|min|dm3|dm³|år|dag|vecka|person)(?![\p{L}\p{N}])`, "gu"), to: (_m, a, b) => `${a} per ${UNIT_BOTTOM[b][0]}` },
  { kind: "unit", lang: "en", re: new RegExp(String.raw`(?<![\p{L}])(${UNIT_TOP})\s?\/\s?(mol|l|kg|g|st|h|s|min|dm3|dm³|år|dag|vecka|person)(?![\p{L}\p{N}])`, "gu"), to: (_m, a, b) => `${a} per ${UNIT_BOTTOM[b][1]}` },
  // O110 F5.6: maths signs and points ("−p" -> "minus p", "⇒" -> "så", "(1, 2)" -> "1, 2", "3:1" -> "3 till 1", "π")
  { kind: "symbol", lang: "sv", re: /\s?−\s?/gu, to: " minus " },
  { kind: "symbol", lang: "en", re: /\s?−\s?/gu, to: " minus " },
  { kind: "symbol", lang: "sv", re: /\s?⇒\s?/gu, to: " så " },
  { kind: "symbol", lang: "en", re: /\s?⇒\s?/gu, to: " so " },
  { kind: "symbol", lang: "*", re: /\((-?\d+(?:[.,]\d+)?)\s*[,;]\s+(-?\d+(?:[.,]\d+)?)\)/gu, to: "$1, $2" },
  { kind: "symbol", lang: "sv", re: /(?<![\d:.,])(\d{1,2}):(\d)(?![\d:])/gu, to: "$1 till $2" },
  { kind: "symbol", lang: "en", re: /(?<![\d:.,])(\d{1,2}):(\d)(?![\d:])/gu, to: "$1 to $2" },
  { kind: "symbol", lang: "*", re: /π\s?/gu, to: "pi " },
  { kind: "formula", lang: "*", re: /([²³])(?=[a-z])/gu, to: "$1 " },
  // O110 F5.11: a glossary line "abundant – riklig" pauses between the two languages
  { kind: "list", lang: "*", re: /(\p{L}|\))\s+[–—]\s+(?=\p{L})/gu, to: "$1, " },
  // a plain hyphen only between words of three letters or more ("x - y" is a minus, said as before)
  { kind: "list", lang: "*", re: /(\p{L}{3,}|\))\s+-\s+(?=\p{L}{3,})/gu, to: "$1, " },
  // an abbreviation that also ends the sentence keeps its stop ("… e.Kr. Vikingarna …")
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])([ef])\.\s?Kr\.(?=\s+\p{Lu})/gu, to: (_m, k) => `${k === "e" ? "efter" : "före"} Kristus.` },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])o\.?\s?s\.?\s?v\.(?=\s+\p{Lu})/giu, to: "och så vidare." },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])m\.\s?m\.(?=\s+\p{Lu})/giu, to: "med mera." },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])etc\.(?=\s+\p{Lu})/giu, to: "etcetera." },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])etc\.(?=\s+\p{Lu})/giu, to: "et cetera." },
  // O110 F5.10: Swedish "in" before a year is Swedish ("USA gick in 1917"); K2's English year rule is for English text
  { kind: "number", lang: "sv", re: /(?<![\p{L}])(in )(1[1-9]\d\d|20\d\d)(?![\d]|[.,:]\d)/gu, to: (_m, pre, y) => pre + numbersToSpeech(y).replace(/\.$/, "") },
  // O110 F5.3: Swedish abbreviations in notes
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}\p{N}])(?<!\d\s)m\.(?=\s+\p{Ll})/gu, to: "med" },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])el\.(?=\s)/giu, to: asIn("eller") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])vs\.?(?=\s)/gu, to: "mot" },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])v\.\s?(?=\d)/giu, to: (m) => (/^V/.test(m) ? "Vecka " : "vecka ") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])(jan|feb|apr|jun|jul|aug|sept?|okt|nov|dec)\.?(?=\s+\d)/gu, to: (_m, k) => MONTHS_SV[k] },
  { kind: "abbreviation", lang: "sv", re: /(?<=\d\s)(jan|feb|apr|jun|jul|aug|sept?|okt|nov|dec)\.?(?![\p{L}])/gu, to: (_m, k) => MONTHS_SV[k] },
  // English
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])c\.\s?(?=\d)/gu, to: "circa " },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])(Jan|Feb|Mar|Apr|Jun|Jul|Aug|Sept?|Oct|Nov|Dec)\.(?=\s+\d)/gu, to: (_m, k) => MONTHS_EN[k.toLowerCase()] },
  // subscript digits are digits ("CO₂" -> "CO2", so the formula's name is found); a coefficient is its own word
  { kind: "formula", lang: "*", re: /[₀-₉]/gu, to: (m) => String(SUB.indexOf(m)) },
  { kind: "formula", lang: "*", re: /(?<![\p{L}\p{N},.])(\d{1,2})(?=(?:[A-Z][a-z]?\d*)*[A-Z][a-z]?\d+(?:[A-Z][a-z]?\d*)*(?![\p{L}\p{N}]))/gu, to: "$1 " },
  // a variable with an index ("y₂ − y₁" -> "y 2 minus y 1", said "y två"); capital letters are element symbols
  { kind: "formula", lang: "*", re: /(?<![\p{L}\p{N}])([a-z])(\d)(?![\p{L}\p{N}])/gu, to: "$1 $2" },
  // two letters squared in a formula are two quantities ("E = mc²" -> "m c i kvadrat")
  { kind: "formula", lang: "*", re: /([=+\-−·×*/]\s*\d*)([a-z])([a-z])(?=[²³])/gu, to: "$1$2 $3" },
  // Swedish abbreviations not covered before
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])(ett\s+)s\.\s?k\.?(?=\s)/giu, to: (_m, a) => `${a}så kallat` },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])s\.\s?k\.?(?=\s)/giu, to: asIn("så kallad") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])fr\.\s?a\.?(?=\s)/giu, to: asIn("framför allt") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])f\.\s?d\.?(?=\s)/giu, to: asIn("före detta") },
  { kind: "abbreviation", lang: "sv", re: /^Ex\.(?=\s)/u, to: "Exempel" },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])tab\.(?=\s)/giu, to: asIn("tabell") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])tel\.(?=\s)/giu, to: asIn("telefon") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])adr\.(?=\s|$)/giu, to: asIn("adress") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])resp\.(?=\s)/giu, to: asIn("respektive") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])kl\.(?=\s)/giu, to: asIn("klockan") },
  { kind: "abbreviation", lang: "sv", re: /(?<![\p{L}])nr\.?(?=\s+\p{N})/giu, to: asIn("nummer") },
  // English abbreviations (digits stay digits: the voice reads them, D182)
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])fig\.(?=\s)/giu, to: asIn("figure") },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])pp\.(?=\s*\p{N})/giu, to: asIn("pages") },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])p\.(?=\s*\p{N})/giu, to: asIn("page") },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])no\.(?=\s*\p{N})/giu, to: asIn("number") },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])ch\.(?=\s*\p{N})/giu, to: asIn("chapter") },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])B\.C\.(?=\s|$)/gu, to: "BC" },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])A\.D\.(?=\s|$)/gu, to: "AD" },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])e\.\s?g\.,?/giu, to: (m) => (/^E/.test(m) ? "For example" : "for example") + (m.endsWith(",") ? "," : "") },
  { kind: "abbreviation", lang: "en", re: /(?<![\p{L}])i\.\s?e\.,?/giu, to: (m) => (/^I/.test(m) ? "That is" : "that is") + (m.endsWith(",") ? "," : "") },
  // last, after the abbreviations ("v. 14." is a week, not a numbered line): a numbered line says its number ("1. Cellkärnan …" -> "Ett, Cellkärnan …"), also after a sentence end; inside
  // running text ("argument: 1) …, 2) …") K75 still drops it
  { kind: "list", lang: "sv", re: /(^|[.!?…]["”»)]*\s+)(\d{1,2})[.)]\s+(?=\p{Lu}|(?<=^\s*\d{1,2}[.)]\s+)\S)/gu, to: (_m, pre, n) => `${pre}${NUM_WORD.sv[Number(n)] ?? n}, ` },
  { kind: "list", lang: "en", re: /(^|[.!?…]["”»)]*\s+)(\d{1,2})[.)]\s+(?=\p{Lu}|(?<=^\s*\d{1,2}[.)]\s+)\S)/gu, to: (_m, pre, n) => `${pre}${NUM_WORD.en[Number(n)] ?? n}, ` },
];
/** K125: version 6's first step (nothing below version 6, so earlier drills keep their hashes). */
export function notesVoice(text: string, lang = "", version = 6): string {
  if (version < 6) return text;
  const L = /^english$/i.test(lang) ? "en" : lang ? "other" : "sv";
  let t = notesLines(text, L);
  // Oscar omtest 00:02 (1): a paragraph with two or more numbered sentences is a list: every number is said, also
  // before a word in lower case ("2. to run – springa"); one number after an abbreviation ("kap. 3.") is no list
  const NUM = /(^|[.!?…]["”»)]*\s+)(\d{1,2})[.)]\s+(?=\S)/gu;
  if (L !== "other" && (t.match(NUM) ?? []).length >= 2) t = t.replace(NUM, (_m, pre, n) => `${pre}${NUM_WORD[L][Number(n)] ?? n}, `);
  for (const r of NOTES_RULES_V6) if (r.lang === "*" || r.lang === L) t = t.replace(r.re, r.to as never);
  return t;
}

/**
 * O110 F5.1: a line break is a pause, as the notes splitter reads it (drill/notes.ts): a line that ends without a stop
 * and is followed by a line in capitals, a digit or a list mark ends a sentence; a line followed by lower case is a
 * sentence broken by the photo (joined, a hyphen at the end mended); a bullet loses its mark; "1." stays (said).
 */
export function notesLines(text: string, L: "sv" | "en" | "other" = "sv"): string {
  if (!/\n/.test(text)) return text;
  // a line with a spaced dash ("abundant – riklig") or a formula ("n = m / M") is a sentence of its own
  const own = (l: string) => /\s[–—-]\s|=/.test(l);
  const ITEM = /^(?:[-•*–▪◦]\s+|\d{1,2}[.)]\s+)/u;
  const raw = text.replace(/\r\n?/g, "\n").split("\n").map((l) => l.trim()).filter(Boolean);
  const isItem = raw.map((l) => ITEM.test(l));
  const lines = raw.map((l) => l.replace(/^[-•*–▪◦]\s+/u, "").replace(/^(\d{1,2})[.)]\s+/u, (m, n) => L === "other" ? m : `${NUM_WORD[L][Number(n)] ?? n}, `));
  let out = "";
  for (let i = 0; i < lines.length; i++) {
    const l = lines[i], next = lines[i + 1];
    // the next line goes on with this sentence only when it is in lower case and not a list item
    const goesOn = next !== undefined && !isItem[i + 1] && /^\p{Ll}/u.test(next) && !own(l) && !own(next);
    if (goesOn && /\p{L}-$/u.test(l)) {
      lines[i + 1] = l.slice(0, -1) + next;
      continue;
    }
    const ends = /[.!?…:;,]["”»)]*$/u.test(l);
    out += (out ? " " : "") + l + (next === undefined || ends || goesOn ? "" : ".");
  }
  return out;
}
