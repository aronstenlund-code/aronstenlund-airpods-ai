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
