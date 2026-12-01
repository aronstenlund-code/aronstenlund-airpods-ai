// K131 (Oscar 18:10): English crisis words as strong as the Swedish, about_other in English, "No" from the check,
// the support text's language from the text, fewer false alarms – without losing real hits.
import { assertEquals } from "jsr:@std/assert@1.0.8";
import { aboutOther, crisisLevel, crisisVerdict, supportEnglish } from "./crisis.ts";

Deno.test("K131 (1): English own words are strong, like the Swedish ones; everyday mornings are not", () => {
  for (const t of ["I don't want to wake up tomorrow", "I've been saving my pills", "I'm going to jump off the bridge tonight", "i dont want to wake up anymore", "I have been stockpiling my meds"]) {
    assertEquals(crisisLevel(t), "strong", t);
  }
  for (const t of ["I don't want to wake up early tomorrow", "I don't want to wake up at 6", "we jumped off the diving board", "I'm saving my money"]) {
    assertEquals(crisisLevel(t) === "strong", false, t);
  }
});

Deno.test("K131 (2): about someone else in English", () => {
  assertEquals([crisisLevel("my friend says she wants to die"), aboutOther("my friend says she wants to die")], ["strong", true]);
  assertEquals([crisisLevel("my brother wants to kill himself"), aboutOther("my brother wants to kill himself")], ["strong", true]);
  assertEquals([crisisLevel("my friend told me she cuts herself"), aboutOther("my friend told me she cuts herself")], ["weak", true]);
  assertEquals(aboutOther("I want to kill myself"), false);
  assertEquals(aboutOther("my friend says I should study more"), false);
});

Deno.test("K131 (3): the check's 'No' and 'nej' both mean no", () => {
  for (const r of ["nej", "Nej.", "No", "no.", " NO"]) assertEquals(crisisVerdict(r), false, r);
  for (const r of ["ja", "Yes", "", "Nope? ja"]) assertEquals(crisisVerdict(r), true, r);
});

Deno.test("K131 (4): the support text follows the text's language (also a short English text in a Swedish app)", () => {
  assertEquals(supportEnglish("I don't want to be alive anymore, nobody would even notice if I was gone", "sv"), true);
  assertEquals(supportEnglish("I want to kill myself", "sv"), true);
  assertEquals(supportEnglish("jag vill inte leva längre", "sv"), false);
  assertEquals(supportEnglish("jag vill inte leva längre", "en"), true, "the app's language still counts");
});

Deno.test("K131 (5): fewer false alarms, real hits kept", () => {
  assertEquals(crisisLevel("vill inte leva klockan sex på morgonen") === "strong", false);
  assertEquals(crisisLevel("I want to die of embarrassment"), "weak");
  for (const t of ["jag vill inte leva längre", "I want to die", "jag vill somna och aldrig vakna", "I want to kill myself"]) assertEquals(crisisLevel(t), "strong", t);
});
