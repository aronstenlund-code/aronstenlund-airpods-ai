// K125 (3) (D276, notes read in the AirPods): abbreviations, formulas, lists and numbering said naturally in Swedish
// and English, from voice rules version 6. Version 5 (drills made before) reads exactly as before, so their audio
// hashes hold and nothing is made or counted again.
import { assertEquals } from "jsr:@std/assert@1.0.8";
import { voiceText } from "./handler.ts";
import { VOICE_RULES_VERSION } from "./voicerules.ts";

const sv = (t: string) => voiceText(t, "", 6);
const en = (t: string) => voiceText(t, "English", 6);

Deno.test("K125: new drills get voice rules version 6", () => {
  assertEquals(VOICE_RULES_VERSION, 6);
});

Deno.test("K125 sv: abbreviations in notes are said in full, with the right case", () => {
  const cases: [string, string][] = [
    ["En s.k. katalysator.", "En så kallad katalysator."],
    ["Ett s.k. grundämne.", "Ett så kallat grundämne."],
    ["Det gäller fr.a. växter.", "Det gäller framför allt växter."],
    ["Hen är f.d. lärare.", "Hen är före detta lärare."],
    ["Ex. på detta är vatten.", "Exempel på detta är vatten."],
    ["Se tab. 2.", "Se tabell två."],
    ["Mötet kl. 14 resp. 16.", "Mötet klockan fjorton respektive sexton."],
    ["Nr. 5 är rätt.", "Nummer fem är rätt."],
    ["Kl. 08.15 börjar provet.", "Klockan åtta och femton börjar provet."],
    ["Växter behöver t.ex. ljus och bl.a. vatten, dvs. ca 30 %.", "Växter behöver till exempel ljus och bland annat vatten, det vill säga cirka trettio procent."],
  ];
  for (const [t, want] of cases) assertEquals(sv(t), want, t);
});

Deno.test("K125 en: abbreviations in notes are said in full", () => {
  const cases: [string, string][] = [
    ["See fig. 3 and p. 4.", "See figure 3 and page 4."],
    ["Read pp. 4-7.", "Read pages 4-7."],
    ["No. 5 is right.", "Number 5 is right."],
    ["Ch. 2 covers cells.", "Chapter 2 covers cells."],
    ["In 44 B.C. Caesar died.", "In 44 BC Caesar died."],
    ["e.g. water, i.e. H2O.", "for example water, that is H two O."], // O105-3: next to its own name, as written
  ];
  for (const [t, want] of cases) assertEquals(en(t), want, t);
});

Deno.test("K125: formulas with subscripts and coefficients, and two letters squared", () => {
  assertEquals(sv("Fotosyntes: 6CO₂ + 6H₂O → C₆H₁₂O₆ + 6O₂"), "Fotosyntes: sex koldioxid plus sex vatten ger glukos plus sex syre.");
  assertEquals(sv("Formeln är E = mc²."), "Formeln är E är lika med m c i kvadrat.");
  assertEquals(en("The formula is E = mc²."), "The formula is E equals m c squared.");
  // not a formula: 3D, 5G and 4K stay as they are
  assertEquals(sv("Filmen är i 3D och mobilen har 5G."), voiceText("Filmen är i 3D och mobilen har 5G.", "", 5));
});

Deno.test("K125: a numbered line says its number; a bullet is a sentence of its own; numbering inside running text stays unsaid (K75)", () => {
  assertEquals(sv("1. Cellkärnan styr cellen."), "Ett, Cellkärnan styr cellen.");
  assertEquals(sv("2) Mitokondrien gör energi"), "Två, Mitokondrien gör energi.");
  assertEquals(en("1. The nucleus controls the cell."), "One, The nucleus controls the cell.");
  assertEquals(sv("- Mitokondrien gör energi"), "Mitokondrien gör energi.");
  assertEquals(sv("Argument: 1) tonåringar sover mer, 2) de lär sig bättre."), voiceText("Argument: 1) tonåringar sover mer, 2) de lär sig bättre.", "", 5));
});

Deno.test("K125: version 5 reads exactly as before (old drills keep their hashes)", () => {
  assertEquals(voiceText("1. Cellkärnan styr cellen.", "", 5), "Cellkärnan styr cellen.");
  assertEquals(voiceText("En s.k. katalysator.", "", 5), "En s.k. katalysator.");
  assertEquals(voiceText("See fig. 3 and p. 4.", "English", 5), "See fig. 3 and p. 4.");
});

// Oscar O110 F5 (voiceText over 30 school notes, scripts/qa/o110/notes.json): the notes as students write them.
const notes = Object.fromEntries((JSON.parse(Deno.readTextFileSync(new URL("../../../../scripts/qa/o110/notes.json", import.meta.url))) as { id: string; lang: string; text: string }[]).map((n) => [n.id, n]));
const say = (id: string) => voiceText(notes[id].text, notes[id].lang === "en" ? "en" : "", 6);
const has = (id: string, ...parts: string[]) => { const s = say(id); for (const p of parts) assertEquals(s.includes(p), true, `${id}: "${p}" in "${s}"`); };
const hasNot = (id: string, ...parts: string[]) => { const s = say(id); for (const p of parts) assertEquals(s.includes(p), false, `${id}: no "${p}" in "${s}"`); };

Deno.test("O110 F5.1: a line break and a list mark are a pause; numbered steps say their number", () => {
  has("H1", "Franska revolutionen. Började");
  has("H3", "nittonhundraarton. Ett, Skotten i Sarajevo", "Två, Allianser");
  has("K1", "Syror och baser. pH");
});

Deno.test("O110 F5.3: abbreviations in Swedish notes (m., el., vs, okt., nov, dec.) and English (c.)", () => {
  has("H2", "Bröt med katolska kyrkan");
  has("H5", "USA mot Sovjet", "oktober nittonhundrasextiotvå", "nionde november", "december nittonhundranittioett");
  has("M1", "x är lika med två eller x är lika med fyra");
  has("H4", "circa 1760");
});

Deno.test("O110 F5.4–7: units per, minus, ⇒, coordinates, ratios, π", () => {
  has("K3", "gram per mol");
  hasNot("K1", "newton");
  has("M1", "minus p");
  hasNot("M1", "−");
  has("M2", "så c är lika med fem");
  has("M4", "punkterna ett, två och tre, åtta", "m är lika med minus ett");
  has("B2", "tre till ett");
  has("M5", "pi r squared");
  hasNot("M5", "π");
});

Deno.test("O110 F5.9–11: the English path (lang en) normalises; Swedish 'in' before a year stays Swedish; a glossary pauses between the languages", () => {
  has("H4", "Europe and the USA");
  has("H3", "in nittonhundrasjutton");
  hasNot("H3", "nineteen");
  has("E1", "abundant, riklig");
});

Deno.test("K125: a minus written with spaces between letters stays a minus", () => {
  assertEquals(sv("Formeln är x - y = z."), voiceText("Formeln är x - y = z.", "", 5));
  assertEquals(sv("abundant - riklig").startsWith("abundant, riklig"), true);
});

Deno.test("K125: a number after an abbreviation's stop is not a numbered line ('kap. 3. pH 7', O105 TT3)", () => {
  assertEquals(sv("Läs s. 45–47 och kap. 3. pH 7 är neutralt."), voiceText("Läs s. 45–47 och kap. 3. pH 7 är neutralt.", "", 5));
});

Deno.test("O110 F5 review: glossary and formula lines stay apart, items in lower case say their number, y₂, ->, e.Kr. before a new sentence", () => {
  has("E1", "Vocabulary, week 12. abundant, riklig. reluctant, motvillig."); // a stop between the pairs (the case of the word is kept)
  has("E2", "Glosor vecka fjorton. Ett, dog, hund. Två, to run");
  has("K3", "gram per mol. n är lika med m delat med M"); // the formula keeps its small n
  has("M4", "y två minus y ett");
  has("O2", "efter Kristus. Vikingarna");
  assertEquals(en("The sun heats the ocean -> water vapour rises."), "The sun heats the ocean, so water vapour rises.");
  assertEquals(sv("a = 3 => b = 4").includes("så b"), true);
});

Deno.test("Oscar O110 omtest (4)(5): '≈' is 'är ungefär', an arrow chain is 'till'/'to', '(≈' is 'about'; one arrow stays 'ger'/'gives'", () => {
  assertEquals(sv("HCl pH ≈ 1"), "Saltsyra pH är ungefär ett.");
  assertEquals(sv("x ≈ 3,14"), "x är ungefär tre komma ett fyra.");
  assertEquals(en("Energy flow: sun → producers → consumers (≈ 10 % per level)."), "Energy flow: sun to producers to consumers, about 10 percent per level.");
  assertEquals(sv("Energiflöde: sol → producenter → konsumenter.").includes("sol till producenter till konsumenter"), true);
  assertEquals(sv("CO2 + H2O → C6H12O6 + O2"), "Koldioxid plus vatten ger glukos plus syre.");

  assertEquals(sv("Förändringsfaktor: ökning 12 % → 1,12, minskning 12 % → 0,88.").includes("ökning tolv procent ger ett komma ett två"), true, "not a chain");
});

Deno.test("Oscar omtest 00:02 (1)(2): every numbered line in a paragraph says its number; '≈' after a verb is just 'ungefär'", () => {
  assertEquals(sv("Glosor vecka 14\n1. dog – hund\n2. to run – springa\n3. cheap – billig"), "Glosor vecka fjorton. Ett, dog, hund. Två, to run, springa. Tre, cheap, billig.");
  assertEquals(sv("1. dog – hund. 2. to run – springa. 3. cheap – billig."), "Ett, dog, hund. Två, to run, springa. Tre, cheap, billig.");
  assertEquals(sv("Saltsyra har pH ≈ 1."), "Saltsyra har pH ungefär ett.");
  assertEquals(sv("Temperaturen är ≈ 20 grader."), "Temperaturen är ungefär tjugo grader.");
  assertEquals(sv("HCl pH ≈ 1"), "Saltsyra pH är ungefär ett.");
  assertEquals(sv("Läs s. 45–47 och kap. 3. pH 7 är neutralt."), voiceText("Läs s. 45–47 och kap. 3. pH 7 är neutralt.", "", 5), "one number after an abbreviation is still no list");
});

Deno.test("Oscar omtest 09:02: '≈' after an English verb is only 'about'", () => {
  assertEquals(en("The population is ≈ 10 million."), "The population is about 10 million.");
  assertEquals(en("It weighs ≈ 5 kg."), "It weighs about 5 kilograms.");
  assertEquals(en("A ≈ 12.57"), "A is about 12.57.");
});

Deno.test("Oscar omtest 09:02: after 'gives'/'ger' a new subject follows, so '≈' stays 'is about'/'är ungefär' (WM5)", () => {
  assertEquals(en("For example, r = 2 cm gives A ≈ 12.57 cm².").includes("gives A is about 12.57"), true);
  assertEquals(sv("x = 2 ger y ≈ 4.").includes("ger y är ungefär fyra"), true);
});
