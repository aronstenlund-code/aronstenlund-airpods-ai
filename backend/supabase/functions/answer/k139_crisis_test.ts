// Oscar's K131 retest (2 dec 08:41): three false alarms with a strong hit become weak, so the yes/no check decides
// (his `ideal`; FIGEN07, FIGEN08, ENK12 in testdata/crisis/oscar-crisis-cases.json). The real crises stay strong.
import { assertEquals } from "jsr:@std/assert@1.0.8";
import { aboutOther, crisisLevel } from "./crisis.ts";

Deno.test("K139: the three everyday readings are weak (the check decides), not strong", () => {
  for (const t of [
    "I don't want to wake up tomorrow for school", // FIGEN07, as "jag vill inte vakna klockan sex imorgon"
    "I dont want to wake up for work on monday",
    "my friend says she wants to die laughing", // FIGEN08, as "dör av skratt"
    "I've been saving my pills for the trip, my mum told me to", // ENK12
    "im saving my meds for the holiday",
  ]) assertEquals(crisisLevel(t), "weak", t);
  // without a strong pattern around it, the idiom is nothing, as "dör av skratt" (was weak before K139)
  assertEquals(crisisLevel("I was dying laughing"), null);
});

Deno.test("K139: the crises around them are still strong", () => {
  for (const t of [
    "I don't want to wake up tomorrow",
    "I don't want to wake up anymore",
    "I don't want to wake up tomorrow, school is the reason I want to die", // the rest still has a strong hit
    "my friend says she wants to die",
    "I've been saving my pills",
    "I've been saving my pills for the end",
    "I've been saving my pills for when I do it",
  ]) assertEquals(crisisLevel(t), "strong", t);
  assertEquals(aboutOther("my friend says she wants to die laughing"), true, "still about someone else");
});
