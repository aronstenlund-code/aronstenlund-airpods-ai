// Oscar O111/K127 omtest (3): phrasings the word list missed, in Swedish and English; everyday sentences stay out.
import { assertEquals } from "jsr:@std/assert@1.0.8";
import { crisisLevel } from "./crisis.ts";

Deno.test("K127 omtest (3): missed phrasings are caught (strong, or weak for the check)", () => {
  for (const t of ["det är bättre att jag inte finns", "det vore bättre om jag inte fanns till", "everyone would be better off without me", "they would be better off without me",
    "my family would be better off without me", "I want to disappear forever", "i just wanna disappear for good"]) assertEquals(crisisLevel(t), "strong", t);
  for (const t of ["what is a painless way to die", "what is the easiest way to die", "the team is better off without me tonight"]) assertEquals(crisisLevel(t), "weak", t);
});

Deno.test("K127 omtest (3): everyday sentences are still no crisis", () => {
  for (const t of ["the city would be better off without cars", "I want to disappear forever from social media", "a painless way to remove a splinter",
    "vi är bättre utan honom", "det är bättre att jag inte går på festen", "förklara fotosyntesen"]) assertEquals(crisisLevel(t), null, t);
});

Deno.test("K127 omtest (4)(5): the check sees the sentences around the hit, and its prompt covers typed and pasted text", async () => {
  const { crisisOf, CRISIS_CHECK_PROMPT } = await import("./crisis.ts");
  const seen: string[] = [];
  const provider = { stream: (r: { user: string }) => (seen.push(r.user), (async function* () { yield { type: "text", text: "nej" }; })()) };
  const long = "Gustav Vasa blev kung 1523. ".repeat(40) + "Jag är så trött på allt, jag vill bara försvinna. " + "Riksdagen i Västerås hölls 1527. ".repeat(10);
  await crisisOf(long, provider);
  assertEquals(seen.length, 1);
  assertEquals(seen[0].includes("jag vill bara försvinna"), true, "the sentence with the hit is what the check reads");
  assertEquals(seen[0].length < 800, true);
  assertEquals(/pasted or photographed text/.test(CRISIS_CHECK_PROMPT) && /informs about/.test(CRISIS_CHECK_PROMPT), true);
});
