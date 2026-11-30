// Oscar omtest of 09:20 (queue line 506): the prompts no longer contradict themselves where the model had to guess.
import { assert } from "jsr:@std/assert@1.0.8";

Deno.test("506 (1)(2): the wingman writes in <language>; the sad-or-serious rule wins over the style", async () => {
  const { SYSTEM_PROMPT_RIZZ, SYSTEM_PROMPT_RIZZ_FLIRT } = await import("./rizz.ts");
  for (const p of [SYSTEM_PROMPT_RIZZ, SYSTEM_PROMPT_RIZZ_FLIRT]) {
    assert(/plain spoken language of <language>/.test(p));
    assert(/this rule wins over the style/.test(p));
  }
});

Deno.test("506 (3)(5)(6): the answer writer never pads to reach long_words; the question check is not only for Swedish exams; an asked length wins over five to eight", async () => {
  const { SYSTEM_PROMPT_DRILL_ANSWERS, SYSTEM_PROMPT_DRILL_SHORTEN } = await import("../exam/drill.ts");
  const { STUDY_STYLE } = await import("./prompt.ts");
  assert(/never pad it with facts the notes do not give/.test(SYSTEM_PROMPT_DRILL_ANSWERS));
  assert(/^You check exam questions \(usually Swedish\)/.test(SYSTEM_PROMPT_DRILL_SHORTEN));
  assert(/unless the student asked for a length/.test(STUDY_STYLE));
});

Deno.test("Oscar omtest 00:02 (3)(4): the answer writer may explain a mechanism the notes name, never add one; DNA/ATP allowed; the wingman's turn-around example does not ask", async () => {
  const { SYSTEM_PROMPT_DRILL_ANSWERS } = await import("../exam/drill.ts");
  const { SYSTEM_PROMPT_RIZZ } = await import("./rizz.ts");
  assert(!/may fill out a mechanism/.test(SYSTEM_PROMPT_DRILL_ANSWERS));
  assert(/may explain in plain words a mechanism the notes name/.test(SYSTEM_PROMPT_DRILL_ANSWERS));
  assert(/abbreviations the notes use as names \(DNA, ATP\) are fine/.test(SYSTEM_PROMPT_DRILL_ANSWERS));
  assert(/Det är en lång historia/.test(SYSTEM_PROMPT_RIZZ) && !/Jag är mer intresserad av vad du har gjort/.test(SYSTEM_PROMPT_RIZZ));
});
